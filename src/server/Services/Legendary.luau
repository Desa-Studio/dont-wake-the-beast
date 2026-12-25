--!strict
-- Legendary: one Legendary beast at a time, asleep in a biome picked at random (decision D81). It comes
-- with the dawn of a night, 600 and 900 s after the last one, in turns (NightRules, spec 007 J1). The only module that publishes the `legendary` key, to every session: which one
-- waits and in which biome. It stops being the Legendary once a player captures it; from then on it
-- is a beast like the others, but its story goes on: every session hears who caught it, that it got away
-- and where, and who got it home (the `legendaryStory` key). One nobody captured vanishes when the next
-- one comes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Legendary)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local LegendaryRules = require(ReplicatedStorage.Shared.Rules.LegendaryRules)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local BiomeTypes = require(ReplicatedStorage.Shared.Types.Biome)
local Context = require(ReplicatedStorage.Shared.Types.Context)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Stage = BiomeTypes.LegendaryStage

local KEY, STORY_KEY = "legendary", "legendaryStory"

local Legendary = {}

Legendary.name = "Legendary"

local ctx: ServerContext
local rng: Random
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
-- The Legendary that waits and what the clients know of it.
local currentId: string? = nil
local view: BiomeTypes.LegendaryView? = nil
-- The Legendary beasts somebody caught and did not get home yet, each with the last step of its story, and
-- how many steps were told.
local caught: { [string]: BiomeTypes.LegendaryStory } = {}
local steps = 0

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

-- Tells every session the next step of the story of `beastId`, a beast `species`.
local function tell(
	session: Session,
	beastId: string,
	species: string,
	stage: Stage,
	biome: string?
)
	steps += 1
	local story: BiomeTypes.LegendaryStory = table.freeze({
		number = steps,
		stage = stage,
		species = species,
		who = session.player.DisplayName,
		biome = biome,
		plot = if stage == "home" then ctx.World.plotOf(session) else nil,
	})
	caught[beastId] = if stage == "home" then nil else story
	for _, listener in ctx.PlayerSession.all() do
		if listener.state == "ready" then
			ctx.PlayerStateSync.set(listener, STORY_KEY, story)
		end
	end
end

-- The player of `session` captured the beast `beastId`, asleep or loose. If it was the Legendary, none
-- waits any more.
local function onLoaded(session: Session, beastId: string)
	if beastId == currentId then
		setCurrent(nil, nil)
	end
	local beast = ctx.Beasts.get(beastId)
	if beast and BeastRegistry.get(beast.species).rarity == "Legendary" then
		tell(session, beastId, beast.species, "caught")
	end
end

-- Tells that the Legendary beasts the player of `session` was carrying got away: an awake one runs, and
-- one that sleeps stays where they fell.
local function onLost(session: Session)
	for beastId, story in caught do
		local beast = ctx.Beasts.get(beastId)
		if beast == nil or beast.state == "Gone" then
			caught[beastId] = nil
		elseif
			beast.state == "Loose"
			and beast.lostBy == session.userId
			and story.stage == "caught"
		then
			local biome = WorldLayout.biomeAt(beast.position.Z)
			tell(session, beastId, beast.species, "escaped", biome)
		end
	end
end

local function onDelivered(session: Session, beastId: string)
	local story = caught[beastId]
	if story then
		tell(session, beastId, story.species, "home")
	end
end

-- Stores dependencies and creates state. Must not yield.
function Legendary.init(context: ServerContext)
	ctx = context
	rng = Random.new(SpawnRules.seedOf(context.deps))
end

-- Follows the nights and tells every session, once ready, which one waits.
function Legendary.start()
	connections:Connect(ctx.PlayerSession.SessionReady, publish)
	connections:Connect(ctx.Trip.BeastLoaded, onLoaded)
	connections:Connect(ctx.Trip.BeastEscaped, onLost)
	connections:Connect(ctx.Trip.TripEnded, onLost)
	connections:Connect(ctx.Trip.BeastDelivered, onDelivered)
	connections:Connect(ctx.Night.Dawned, function(index: number)
		if NightRules.bringsLegendary(index) then
			Legendary.spawnNow()
		end
	end)
end

-- The id of the Legendary that waits to be captured, or nil.
function Legendary.current(): string?
	return currentId
end

-- Spawns the next Legendary now and returns its id; the hour of the one after stays as it was.
-- The one before vanishes if it still sleeps: one that a player got goes on its way.
function Legendary.spawnNow(): string?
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
	local mutation = SpawnRules.rollMutation(rng, ctx.Night.mutationFactor())
	local beastId = ctx.Beasts.spawn(species, position, mutation)
	-- Beasts knows how high a beast lies on the ground.
	ctx.Beasts.moveTo(beastId, position)
	local at = table.freeze({ x = position.X, z = position.Z })
	setCurrent(beastId, table.freeze({ species = species, biome = biome, at = at }))
	return beastId
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.LegendaryService = Legendary

return service
