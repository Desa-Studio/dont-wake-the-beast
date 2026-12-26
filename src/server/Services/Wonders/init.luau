--!strict
-- Wonders: what makes a good mutation something for the whole server (spec 007, J4). The only module that
-- publishes `wonders`, the rare beasts that sleep and where, and `star`, the one about to fall; the
-- clients draw both. A star falls after the dawn of every other night on a normal beast of a biome that
-- somebody past the tutorial has open and gives it a mutation; when that beast stops being there for it, it turns to the
-- nearest one of the same biome. As a Golden Hour begins, many of those asleep get one too (HourTurns).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Wonders)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local StarRules = require(ReplicatedStorage.Shared.Rules.StarRules)
local TutorialRules = require(ReplicatedStorage.Shared.Rules.TutorialRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Wonder = require(ReplicatedStorage.Shared.Types.Wonder)
local HourTurns = require(script.HourTurns)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Record = Beast.Record

local WONDERS, STAR = "wonders", "star"

local Wonders = {}

Wonders.name = "Wonders"

local ctx: ServerContext
local rng: Random
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
-- The rare beasts that sleep, in the order they came.
local wonders: { Wonder.WonderView } = {}
-- The star on its way or that has just fallen, when the next one falls, on the clock of the night, and when this one was last
-- checked.
local star: Wonder.StarView? = nil
local nextAt = math.huge
local checkedAt = 0

-- The clock the clients share with the server (decision D53).
local function now(): number
	local serverTime = ctx.deps.serverTime
	return if serverTime then serverTime() else ctx.deps.clock()
end

-- Tells every ready session, or `session` alone, what `key` is now.
local function publish(key: string, value: unknown, session: Session?)
	for _, one in if session then { session } else ctx.PlayerSession.all() do
		if one.state == "ready" then
			ctx.PlayerStateSync.set(one, key, value)
		end
	end
end

local function setStar(view: Wonder.StarView?)
	star = view
	publish(STAR, view)
end

-- What the whole server runs for in `record`, or nil when it is not told of it: nobody else sees one that was laid
-- for a player.
local function kindOf(record: Record): Wonder.Kind?
	if record.laidFor then
		return nil
	elseif BeastRegistry.get(record.species).rarity == "Legendary" then
		return "Legendary"
	end
	local mutation = record.mutation
	return if mutation and Config.Told[mutation] then mutation else nil
end

-- Tells everybody of `record`, if it is worth it; `fell` when a star made it so.
local function add(record: Record, fell: boolean)
	local kind = kindOf(record)
	if kind == nil then
		return
	end
	-- A new list each time: what was sent does not change.
	wonders = table.clone(wonders)
	table.insert(
		wonders,
		table.freeze({
			id = record.id,
			species = record.species,
			kind = kind,
			biome = BeastRegistry.get(record.species).biome,
			x = record.position.X,
			z = record.position.Z,
			at = now(),
			fell = fell,
		})
	)
	publish(WONDERS, wonders)
end

-- The beast `beastId` sleeps there no more.
local function remove(beastId: string)
	for index, wonder in wonders do
		if wonder.id == beastId then
			wonders = table.clone(wonders)
			table.remove(wonders, index)
			publish(WONDERS, wonders)
			return
		end
	end
end

-- The star that falls on `record` at `at`.
local function starOn(record: Record, at: number): Wonder.StarView
	return table.freeze({
		id = record.id,
		species = record.species,
		biome = BeastRegistry.get(record.species).biome,
		x = record.position.X,
		z = record.position.Z,
		at = at,
	})
end

-- Whether a star comes for `session`: a new player learns the game first, and one on their very first
-- beast would bring their first rebirth forward (spec 007, J4: the star and the 5 %).
local function isForStars(session: Session): boolean
	local profile = session.profile
	return session.state == "ready"
		and profile ~= nil
		and profile.tutorialStep >= TutorialRules.STEPS
end

-- Calls a star that falls at `at`; false, and none comes, without a beast for it. `forAll` when who is
-- still in the tutorial counts too.
local function call(at: number, forAll: boolean): boolean
	local open: { { string } } = {}
	for _, session in ctx.PlayerSession.all() do
		if isForStars(session) or (forAll and session.state == "ready") then
			table.insert(open, ctx.Biomes.ownedOf(session))
		end
	end
	local record = StarRules.pick(
		ctx.Beasts.all(),
		open,
		rng:NextNumber(),
		rng:NextNumber(),
		ctx.Trip.isCapturing
	)
	if record then
		setStar(starOn(record, at))
	end
	return record ~= nil
end

-- Has `view` fall on another beast when its own is not there for it any more; the star is lost when the
-- biome has none.
local function aim(view: Wonder.StarView)
	local target = ctx.Beasts.get(view.id)
	if target and StarRules.canFall(target, ctx.Trip.isCapturing) then
		return
	end
	local other = StarRules.nearest(ctx.Beasts.all(), view.biome, view, ctx.Trip.isCapturing)
	setStar(if other then starOn(other, view.at) else nil)
end

-- The star falls: its beast changes in front of everybody.
local function land()
	if star then
		aim(star)
	end
	local view = star
	if view == nil then
		return
	end
	local mutation = StarRules.mutationFor(rng:NextNumber())
	ctx.Beasts.mutate(view.id, mutation)
	local fallen = table.clone(view) :: any
	fallen.kind = mutation
	setStar(table.freeze(fallen))
	local record = ctx.Beasts.get(view.id)
	if record then
		add(record, true)
	end
end

-- Moves the star on, up to `time`, on the clock of the players.
local function stepStar(time: number)
	local night = ctx.Night.now()
	if star == nil and night >= nextAt - Config.Star.WarnSeconds then
		-- A tester may have moved the clock past it: that one is lost.
		if night < nextAt then
			call(time + nextAt - night, false)
		end
		nextAt = StarRules.nextFall(math.max(night, nextAt))
	end
	local view = star
	if view == nil then
		return
	elseif view.kind then
		if time >= view.at + Config.Star.TellSeconds then
			setStar(nil)
		end
	elseif time >= view.at then
		land()
	elseif time - checkedAt >= Config.Star.CheckSeconds then
		checkedAt = time
		aim(view)
	end
end

-- Stores dependencies and creates state. Must not yield.
function Wonders.init(context: ServerContext)
	ctx = context
	rng = Random.new(SpawnRules.seedOf(context.deps))
	HourTurns.init(context, {
		hasStar = function(beastId: string): boolean
			return star ~= nil and star.id == beastId
		end,
		turned = function(record: Record)
			add(record, false)
		end,
	})
end

-- Notes the rare beasts there are, follows those that come and go, and starts the clock of the stars.
function Wonders.start()
	for _, record in ctx.Beasts.all() do
		add(record, false)
	end
	connections:Connect(ctx.Beasts.Born, function(record: Record)
		add(record, false)
	end)
	connections:Connect(ctx.Beasts.SleepEnded, remove)
	connections:Connect(ctx.PlayerSession.SessionReady, function(session: Session)
		publish(WONDERS, wonders, session)
		publish(STAR, star, session)
	end)
	nextAt = StarRules.nextFall(ctx.Night.now())
	connections:Connect(ctx.deps.frame, function()
		debug.profilebegin("Wonders")
		stepStar(now())
		HourTurns.step(now())
		debug.profileend()
	end)
end

-- Calls a star now, WarnSeconds before it falls; false when one is on its way or no beast is there for
-- it. For testers: it comes in the tutorial too.
function Wonders.callStar(): boolean
	return star == nil and call(now() + Config.Star.WarnSeconds, true)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.WondersService = Wonders

return service
