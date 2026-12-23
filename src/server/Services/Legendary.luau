--!strict
-- Legendary: one Legendary beast at a time, asleep in a biome picked at random, every 600 to 900 s
-- (decision D81). The only module that publishes the `legendary` key, to every session: which one
-- waits and in which biome. It stops being the Legendary once a player captures it; from then on it
-- is a beast like the others. One nobody captured vanishes when the next one comes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Legendary)
local LegendaryRules = require(ReplicatedStorage.Shared.Rules.LegendaryRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local BiomeTypes = require(ReplicatedStorage.Shared.Types.Biome)
local Context = require(ReplicatedStorage.Shared.Types.Context)

type ServerContext = Context.ServerContext
type Session = Context.Session

local KEY = "legendary"

local Legendary = {}

Legendary.name = "Legendary"

local ctx: ServerContext
local rng: Random
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
-- The Legendary that waits, what the clients know of it and when the next one comes.
local currentId: string? = nil
local view: BiomeTypes.LegendaryView? = nil
local nextAt = math.huge

-- Tells the client of a ready `session` which Legendary waits, or that none does.
local function publish(session: Session)
	if session.state == "ready" then
		ctx.PlayerStateSync.set(session, KEY, view)
	end
end

-- Makes `beastId`, seen as `newView`, the Legendary that waits, or nobody with nil, and tells
-- every session.
local function setCurrent(beastId: string?, newView: BiomeTypes.LegendaryView?)
	currentId, view = beastId, newView
	for _, session in ctx.PlayerSession.all() do
		publish(session)
	end
end

-- A player captured the beast `beastId`: if it was the Legendary, none waits any more.
local function onLoaded(_session: Session, beastId: string)
	if beastId == currentId then
		setCurrent(nil, nil)
	end
end

-- Stores dependencies and creates state. Must not yield.
function Legendary.init(context: ServerContext)
	ctx = context
	rng = Random.new(SpawnRules.seedOf(context.deps))
end

-- Starts the clock of the first Legendary and tells every session, once ready, which one waits.
function Legendary.start()
	nextAt = LegendaryRules.nextAt(ctx.deps.clock(), rng:NextNumber())
	connections:Connect(ctx.PlayerSession.SessionReady, publish)
	connections:Connect(ctx.Trip.BeastLoaded, onLoaded)
	connections:Connect(ctx.deps.frame, function()
		debug.profilebegin("Legendary")
		if ctx.deps.clock() >= nextAt then
			Legendary.spawnNow()
		end
		debug.profileend()
	end)
end

-- The id of the Legendary that waits to be captured, or nil.
function Legendary.current(): string?
	return currentId
end

-- Spawns the next Legendary now and returns its id; the time to the one after counts from here.
-- The one before vanishes if it still sleeps: one that a player got goes on its way.
function Legendary.spawnNow(): string?
	nextAt = LegendaryRules.nextAt(ctx.deps.clock(), rng:NextNumber())
	if currentId then
		ctx.Beasts.apply(currentId, "Vanished")
	end
	local biome = LegendaryRules.pick(WorldLayout.biomes(), rng:NextNumber())
	local species = LegendaryRules.speciesOf(biome)
	if species == nil then
		return nil
	end
	local blocked = SpawnRules.blocked(SpawnRules.seedOf(ctx.deps), biome)
	local band = { from = Config.From, to = Config.To }
	local point = SpawnRules.drawClear(rng, biome, band, blocked)
	local position = Vector3.new(point.x, 0, point.z)
	local beastId = ctx.Beasts.spawn(species, position, SpawnRules.rollMutation(rng))
	-- Beasts knows how high a beast lies on the ground.
	ctx.Beasts.moveTo(beastId, position)
	setCurrent(beastId, table.freeze({ species = species, biome = biome }))
	return beastId
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.LegendaryService = Legendary

return service
