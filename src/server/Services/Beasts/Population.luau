--!strict
-- Population: the beasts of every biome and the records the server keeps. At start each spot of
-- SpawnRules.points of each biome of Rules/WorldLayout, in order, holds a sleeping beast;
-- RespawnSeconds after its beast is captured, the spot holds a new beast, with a new id, at
-- another point of its band (decision D56); in the first biome, where everybody starts, that wait is
-- shared among the players who hunt there (N-D01 of spec 009). Each beast rolls its mutation from the server's
-- generator when it fills a spot (decision D67), and its size from another one, so that the sizes
-- change no other roll (decision D96). While it is night no spot refills: at dawn every empty one does,
-- at once (spec 007, J1). The record of a beast that is Penned or Gone is
-- dropped RecordKeepSeconds later.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Trip)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local SizeRules = require(ReplicatedStorage.Shared.Rules.SizeRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Context = require(ReplicatedStorage.Shared.Types.Context)

type ServerContext = Context.ServerContext

-- What Population asks of Beasts: to make a sleeping beast and to drop the record of one.
export type Hooks = {
	read spawn: (
		speciesId: string,
		point: WorldLayout.Point,
		mutation: Beast.Mutation?,
		size: Beast.Size?
	) -> string,
	read drop: (beastId: string) -> (),
}

-- A spot of a biome: its species, where its beast sleeps and, while empty, when it refills.
type Spot = { biome: string, species: string, point: WorldLayout.Point, refillAt: number? }

local SCOPE = "Beasts"

local Population = {}

local ctx: ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
local hooks: Hooks
local rng: Random
-- Where the sizes come from: one generator for every biome, made at start.
local sizeRng: Random
-- The spots, the spot of each sleeping beast that came from one, and when each record that left
-- the world is dropped. No other module writes them.
local spots: { Spot } = {}
local spotOf: { [string]: Spot } = {}
local dropAt: { [string]: number } = {}
-- When each player, by UserId, last took a beast of the first biome. No other module writes it.
local huntedAt: { [number]: number } = {}
-- Where no beast sleeps in each biome: its rocks and the patrols of its wild beasts.
local blocked: { [string]: { WorldLayout.Zone } } = {}

-- How many players of the server took a beast of the first biome within HunterSeconds before `now`.
local function huntersAt(now: number): number
	local count = 0
	for _, session in ctx.PlayerSession.all() do
		local at = huntedAt[session.userId]
		if at and now - at < Config.HunterSeconds then
			count += 1
		end
	end
	return count
end

-- Stores the context, what Population asks of Beasts and the generator of the new points. Must
-- not yield.
function Population.init(context: ServerContext, beastHooks: Hooks, generator: Random)
	ctx, hooks, rng = context, beastHooks, generator
end

-- Puts a new sleeping beast in `spot`, with the mutation and the size it rolls now.
local function fill(spot: Spot)
	local night: Context.NightService? = ctx.Night
	local mutation = SpawnRules.rollMutation(rng, if night then night.mutationFactor() else 1)
	local size = SizeRules.sizeFor(sizeRng:NextNumber())
	spotOf[hooks.spawn(spot.species, spot.point, mutation, size)] = spot
end

-- Refills `spot` at a new point of its band. When no point can be drawn the spot stays empty and
-- waiting, so the next check tries again, and the failure is counted.
local function refill(spot: Spot)
	local avoid: SpawnRules.Avoid = { previous = spot.point, blocked = blocked[spot.biome] }
	local drawn, point = pcall(SpawnRules.respawnPoint, rng, spot.species, spot.biome, avoid)
	if not drawn then
		Log.count(SCOPE, "respawn_failed")
		Log.warn(SCOPE, `no new point for a {spot.species}: {point}`)
		return
	end
	spot.refillAt = nil
	spot.point = point
	fill(spot)
end

-- The night ended: every empty spot refills now, whatever it had left to wait.
local function dawn()
	for _, spot in spots do
		if spot.refillAt then
			refill(spot)
		end
	end
end

-- Fills every spot of every biome with a sleeping beast, from the server's seed: Meadow first,
-- so it rolls what it rolled when it was the only biome. From then on it follows the nights.
function Population.start()
	local seed = SpawnRules.seedOf(ctx.deps)
	sizeRng = SpawnRules.rngFor(seed, "Meadow", "sizes")
	for _, biome in WorldLayout.biomes() do
		blocked[biome] = SpawnRules.blocked(seed, biome)
		for _, spawn in SpawnRules.points(seed, biome) do
			local spot: Spot = { biome = biome, species = spawn.species, point = spawn.point }
			table.insert(spots, spot)
			fill(spot)
		end
	end
	local night: Context.NightService? = ctx.Night
	if night then
		connections:Connect(night.Dawned, dawn)
	end
end

-- The beast `beastId` was captured at `now`: its spot, if it has one, refills RespawnSeconds
-- later, or sooner once Population.carried says who has it.
function Population.captured(beastId: string, now: number)
	local spot = spotOf[beastId]
	if spot then
		spot.refillAt = now + Config.RespawnSeconds
	end
end

-- The player `userId` has `beast` in their arms at `now`. One of the first biome makes them one of those
-- who hunt there, and the spot it was captured from waits as much less as there are of them: if all of them
-- go on, each has as many new beasts as who plays alone, and no more sleep at once.
function Population.carried(beast: Beast.Record, userId: number, now: number)
	local spot = spotOf[beast.id]
	spotOf[beast.id] = nil
	if BeastRegistry.get(beast.species).biome ~= WorldLayout.biomes()[1] then
		return
	end
	huntedAt[userId] = now
	if spot and spot.refillAt then
		spot.refillAt = now + Config.RespawnSeconds / math.max(huntersAt(now), 1)
	end
end

-- Forgets when the player `userId`, who is leaving, hunted.
function Population.forget(userId: number)
	huntedAt[userId] = nil
end

-- The beast `beastId` left the world at `now`, Penned or Gone: its record goes RecordKeepSeconds
-- later.
function Population.settled(beastId: string, now: number)
	dropAt[beastId] = now + Config.RecordKeepSeconds
end

-- Refills every spot whose time came, unless it is night, and drops every record whose time came.
function Population.check(now: number)
	local night: Context.NightService? = ctx.Night
	local isNight = night ~= nil and night.isAsleep()
	for _, spot in spots do
		local refillAt = spot.refillAt
		if refillAt and now >= refillAt and not isNight then
			refill(spot)
		end
	end
	for beastId, at in dropAt do
		if now >= at then
			dropAt[beastId] = nil
			spotOf[beastId] = nil
			hooks.drop(beastId)
		end
	end
end

return Population
