--!strict
-- Population: the beasts of Meadow and the records the server keeps. At start each spot of
-- SpawnRules.points holds a sleeping beast; RespawnSeconds after its beast is captured, the spot
-- holds a new beast, with a new id, at another point of its band (decision D56). The record of a
-- beast that is Penned or Gone is dropped RecordKeepSeconds later.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Trip)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)

type ServerContext = Context.ServerContext

-- What Population asks of Beasts: to make a sleeping beast and to drop the record of one.
export type Hooks = {
	read spawn: (speciesId: string, point: WorldLayout.Point) -> string,
	read drop: (beastId: string) -> (),
}

-- A spot of the biome: its species, where its beast sleeps and, while empty, when it refills.
type Spot = { species: string, point: WorldLayout.Point, refillAt: number? }

local BIOME = "Meadow"

local Population = {}

local ctx: ServerContext
local hooks: Hooks
local rng: Random
-- The spots, the spot of each sleeping beast that came from one, and when each record that left
-- the world is dropped. No other module writes them.
local spots: { Spot } = {}
local spotOf: { [string]: Spot } = {}
local dropAt: { [string]: number } = {}

-- Stores the context, what Population asks of Beasts and the generator of the new points. Must
-- not yield.
function Population.init(context: ServerContext, beastHooks: Hooks, generator: Random)
	ctx, hooks, rng = context, beastHooks, generator
end

-- Fills every spot of the biome with a sleeping beast, from the server's seed.
function Population.start()
	for _, spawn in SpawnRules.points(SpawnRules.seedOf(ctx.deps), BIOME) do
		local spot: Spot = { species = spawn.species, point = spawn.point }
		table.insert(spots, spot)
		spotOf[hooks.spawn(spot.species, spot.point)] = spot
	end
end

-- The beast `beastId` was captured at `now`: its spot, if it has one, refills RespawnSeconds
-- later.
function Population.captured(beastId: string, now: number)
	local spot = spotOf[beastId]
	if spot then
		spotOf[beastId] = nil
		spot.refillAt = now + Config.RespawnSeconds
	end
end

-- The beast `beastId` left the world at `now`, Penned or Gone: its record goes RecordKeepSeconds
-- later.
function Population.settled(beastId: string, now: number)
	dropAt[beastId] = now + Config.RecordKeepSeconds
end

-- Refills every spot whose time came and drops every record whose time came.
function Population.check(now: number)
	for _, spot in spots do
		local refillAt = spot.refillAt
		if refillAt and now >= refillAt then
			spot.refillAt = nil
			spot.point = SpawnRules.respawnPoint(rng, spot.species, BIOME, spot.point)
			spotOf[hooks.spawn(spot.species, spot.point)] = spot
		end
	end
	for beastId, at in dropAt do
		if now >= at then
			dropAt[beastId] = nil
			hooks.drop(beastId)
		end
	end
end

return Population
