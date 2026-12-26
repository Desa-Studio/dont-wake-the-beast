--!strict
-- GoalControls: what the player is asked to do once the tutorial is over and how much of the next rebirth they have
-- (specs 006 and 009). The server says only which goals were collected and what the errand in course counts, under
-- the state keys `goals` and `goalTally`; how far the player is comes from what the other controllers already know,
-- by the rules the server pays with. A claim is a request (Infra/Requests), one for each goal.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Requests = require(ReplicatedStorage.Shared.Infra.Requests)
local ErrandRules = require(ReplicatedStorage.Shared.Rules.ErrandRules)
local GoalRules = require(ReplicatedStorage.Shared.Rules.GoalRules)
local RebirthRules = require(ReplicatedStorage.Shared.Rules.RebirthRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Goal = require(ReplicatedStorage.Shared.Types.Goal)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Tutorial = require(ReplicatedStorage.Shared.Types.Tutorial)
local HelpCalls = require(script.Parent.Parent.UI.World.HelpCalls)
local Homeward = require(script.Homeward)
local NapOffer = require(script.NapOffer)
local Prize = require(script.Prize)
local Way = require(script.Way)

type ClientContext = ClientContext.ClientContext

local SCOPE = "GoalControls"
local KEY, TALLY_KEY = "goals", "goalTally"
-- How often, at most, the Speed that training makes is news.
local TRAINING_SECONDS = 0.25
-- How often it looks for a beast with a mutation, while the goal of having one is left.
local LOOK_SECONDS = 1
local MUTANT: Tutorial.Wanted = table.freeze({ isMutant = true })

local changed: Packages.Signal<> = Signal.new()
local refused: Packages.Signal<string> = Signal.new()

local GoalControls = {}

GoalControls.name = "GoalControls"

-- Fires when the goal in course, how far the player is or the claim that waits may have changed.
GoalControls.Changed = changed
-- Fires with the code of the server's refusal of a claim.
GoalControls.Refused = refused
-- Hears which goal the HUD says whole now, by its Id; nil for none or for another thing.
GoalControls.noteShown = NapOffer.noteShown

local ctx: ClientContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
-- How many goals the player collected, or nil in the tutorial.
local done: number? = nil
-- What they did of the others; none until the server says.
local tally: Goal.Tally = { big = {}, giant = false, errands = 0, count = 0 }
-- What the player asked for, by goal (`keyOf`), and the last goal this client heard was paid.
local requests: Requests.Requests
local paid: string? = nil
local lastLook = 0
-- Whether one with a mutation that will do sleeps in sight, and when it was last looked for.
local seesMutant, mutantLookedAt = false, 0

local function tell()
	changed:Fire()
end

-- Whether `value` is a whole number of 0 or more.
local function isCount(value: unknown): boolean
	return type(value) == "number" and value >= 0 and value % 1 == 0
end

local function onGoals(value: unknown)
	if value == nil then
		done = nil
	elseif isCount(value) then
		done = value :: number
	else
		Log.warn(SCOPE, "ignored a goals state that is not a whole number of 0 or more")
		return
	end
	tell()
end

local function onTally(value: unknown)
	if value == nil then
		return
	end
	-- Reason: the value crossed the wire; each field is checked before it is kept.
	local fields: { [string]: unknown } = if type(value) == "table" then value :: any else {}
	local isTally = type(fields.big) == "table"
		and type(fields.giant) == "boolean"
		and isCount(fields.errands)
		and isCount(fields.count)
	if isTally then
		-- Reason: every field was checked above.
		tally = value :: any
		tell()
	else
		Log.warn(SCOPE, "ignored a tally of goals that does not have the shape of one")
	end
end

-- The Speed of the player now, as training makes it grow.
local function speedNow(): number
	local serverTime = ctx.deps.serverTime
	return ctx.ProgressControls.speedAt(if serverTime then serverTime() else 0)
end

-- What this client knows of the player for the goals, with `speed`.
local function facts(speed: number): Goal.Facts
	return {
		beasts = #ctx.EconomyControls.pen(),
		speed = speed,
		rebirths = ctx.ProgressControls.rebirths(),
		upgrades = ctx.EconomyControls.upgrades(),
		biomes = ctx.BiomeControls.owned(),
		collection = ctx.CollectionControls.view().obtained,
		coins = ctx.EconomyControls.coins(),
		penSpace = ctx.EconomyControls.penCapacity(),
		giant = tally.giant,
		legendary = Homeward.legendary(ctx, done),
		within = Homeward.within(ctx, done, tally),
		mutant = seesMutant,
		drank = GoalRules.drinkPaid(tally),
		helped = tally.big[Goals.Deeds.Helped] == true,
		tucked = tally.big[Goals.Deeds.Tucked] == true,
		canTuck = NapOffer.isOpen(ctx),
		calls = HelpCalls.isCalled(),
	}
end

-- Looks for a beast with a mutation at `now`, and tells when one comes or goes. Nothing says when a beast
-- comes in sight or its mark changes, so it asks.
local function lookForMutant(now: number)
	if
		done == nil
		or done < #Goals.List
		or tally.big.mutant
		or now - mutantLookedAt < LOOK_SECONDS
	then
		return
	end
	mutantLookedAt = now
	local sees = ctx.TutorialView.sees(MUTANT)
	if sees ~= seesMutant then
		seesMutant = sees
		tell()
	end
end

-- Tells that the Speed grew, a few times a second while the player trains, looks for mutations and times the nap.
local function followFrames()
	local clock, frame = ctx.deps.clock, ctx.deps.frame
	if clock == nil or frame == nil then
		return
	end
	lastLook = clock()
	connections:Connect(frame, function()
		debug.profilebegin(SCOPE)
		local now = clock()
		if now - lastLook >= TRAINING_SECONDS then
			lastLook = now
			if done and ctx.ProgressControls.training() then
				tell()
			end
		end
		lookForMutant(now)
		if NapOffer.look(ctx, now) then
			tell()
		end
		debug.profileend()
	end)
end

-- The coins on the pen changed: a prize that was collected is over from now on, whoever asks for it later.
local function onPile()
	Prize.of(ctx)
	tell()
end

-- Stores dependencies. Must not yield.
function GoalControls.init(context: ClientContext)
	ctx = context
	requests = Requests.new(context, changed, refused)
end

-- Follows the two state keys, from what already arrived, and all that a goal or a rebirth counts.
function GoalControls.start()
	connections:Connect(ctx.ClientState.changed(KEY), onGoals)
	connections:Connect(ctx.ClientState.changed(TALLY_KEY), onTally)
	connections:Connect(ctx.EconomyControls.PenChanged, tell)
	connections:Connect(ctx.EconomyControls.AbsenceChanged, tell)
	connections:Connect(ctx.EconomyControls.UncollectedChanged, onPile)
	connections:Connect(ctx.EconomyControls.RateChanged, tell)
	connections:Connect(ctx.EconomyControls.UpgradesChanged, tell)
	connections:Connect(ctx.EconomyControls.CoinsChanged, tell)
	connections:Connect(ctx.ProgressControls.SpeedChanged, tell)
	connections:Connect(ctx.ProgressControls.TrainingChanged, tell)
	connections:Connect(ctx.ProgressControls.RebirthsChanged, tell)
	connections:Connect(ctx.BiomeControls.Changed, tell)
	connections:Connect(ctx.BiomeControls.LegendaryChanged, tell)
	connections:Connect(ctx.CollectionControls.Changed, tell)
	-- What the player can get home hangs on these too.
	connections:Connect(ctx.CartControls.Changed, tell)
	connections:Connect(ctx.TripControls.CalmChargesChanged, tell)
	connections:Connect(ctx.ClientState.changed("plot"), tell)
	HelpCalls.follow(connections, tell)
	followFrames()
	onTally(ctx.ClientState.get(TALLY_KEY))
	onGoals(ctx.ClientState.get(KEY))
end

-- The goal in course, or nil in the tutorial.
function GoalControls.view(): Goal.GoalView?
	if done == nil then
		return nil
	end
	-- Only with the Speed the server credited, once a second: it would refuse a claim before.
	local known = facts(ctx.ProgressControls.speed())
	local step = GoalRules.next(done, tally, known)
	local running = table.clone(known) :: any
	running.speed = speedNow()
	local have, need = GoalRules.progress(step.goal, running, tally)
	local uncollected = ctx.EconomyControls.uncollected()
	return {
		number = step.number,
		goal = step.goal,
		have = have,
		need = need,
		isMet = step.isMet,
		reward = GoalRules.reward(
			if uncollected then uncollected.rate else 0,
			step.goal,
			known.drank
		),
		giant = if step.goal.Task == "visit"
			then ErrandRules.giantOf(tally.errands, known.biomes)
			else nil,
	}
end

-- What tells the claim of `view` from any other: an errand comes round with the same number.
local function keyOf(view: Goal.GoalView): string
	return if view.goal.Kind == "errand" then `{view.number}:{tally.errands}` else `{view.number}`
end

-- How much of the next rebirth the player has, from 0 to 1; nil in the tutorial and after the last one.
function GoalControls.rebirthProgress(): number?
	if done == nil then
		return nil
	end
	local rebirths = ctx.ProgressControls.rebirths()
	return RebirthRules.progress(rebirths, speedNow(), ctx.EconomyControls.coins())
end

-- Whether the claim of `view` waits. The answer and the state that moves on come apart, in any order: a paid
-- claim waits for the state.
local function isBusy(view: Goal.GoalView): boolean
	local key = keyOf(view)
	return paid == key or requests:isWaiting(key)
end

-- Whether the claim of the goal in course waits.
function GoalControls.isClaiming(): boolean
	local view = GoalControls.view()
	return view ~= nil and isBusy(view)
end

-- What the server answered to the claim `key`; a late answer that paid it counts too.
local function onAnswer(key: string, result: Context.ActionResult, isLate: boolean)
	local view = GoalControls.view()
	if result.ok then
		paid = key
		tell()
	elseif not isLate and view and keyOf(view) == key then
		refused:Fire(result.code)
	end
end

-- Asks the server for the coins of the goal in course, if it is met and no claim of it waits.
function GoalControls.claim()
	local view = GoalControls.view()
	if view == nil or not view.isMet or isBusy(view) then
		return
	end
	local key = keyOf(view)
	requests:ask(key, {
		action = "ClaimGoal",
		args = { goal = view.number },
		about = key,
		onAnswer = function(result: Context.ActionResult, isLate: boolean)
			onAnswer(key, result, isLate)
		end,
	})
end

-- Where the beast that the goal in course has near for the player sleeps; nil for a goal without one, and while it is
-- in their arms.
function GoalControls.beastAt(): WorldLayout.Point?
	local view, value = GoalControls.view(), ctx.ClientState.get("goalBeast")
	if view == nil or view.goal.Lay == nil or view.isMet or type(value) ~= "table" then
		return nil
	end
	-- Reason: the value crossed the wire; both fields are checked before they are used.
	local place = value :: { [string]: any }
	local isPlace = type(place.x) == "number"
		and type(place.z) == "number"
		and math.abs(place.x) + math.abs(place.z) < math.huge
	return if isPlace then { x = place.x, z = place.z } else nil
end

-- Which beasts, or which giant, will do for `view`.
local function wantedFor(view: Goal.GoalView): Tutorial.Wanted
	local goal = view.goal
	local species = if goal.Kind == "legendary" then Homeward.legendary(ctx, done) else nil
	local waiting = ctx.BiomeControls.legendary()
	return {
		spot = GoalControls.beastAt(),
		biome = goal.Biome,
		isEpic = goal.Kind == "epic",
		rarity = goal.Rarity,
		isMutant = if goal.Kind == "mutant" then true else nil,
		species = species,
		at = if species and waiting then waiting.at else nil,
		giant = view.giant,
	}
end

-- Shows the way to where the goal in course is done, until that one is met or collected.
function GoalControls.lead()
	local view = GoalControls.view()
	if view then
		local wanted = wantedFor(view)
		Way.guide(ctx, view.goal.Place, wanted, function()
			local known = facts(ctx.ProgressControls.speed())
			-- It is still there, and the player cannot get it home any more.
			local isBeyond = known.legendary == nil and Homeward.isStill(ctx, wanted.at)
			local hasLeft = wanted.spot ~= nil and GoalControls.beastAt() == nil
			local isGone = done == nil or isBeyond or hasLeft
			return isGone or GoalRules.isOver(view.number, done :: number, tally, known)
		end)
	end
end

-- Shows the way to the rebirth, while the player can do it.
function GoalControls.leadToRebirth()
	Way.guide(ctx, "Rebirth", {}, function()
		return GoalControls.rebirthProgress() ~= 1
	end)
end

-- The coins that wait on the pen of who was away while it made them; nil once collected and in the tutorial.
function GoalControls.prize(): number?
	return if done == nil then nil else Prize.of(ctx)
end

-- Shows the way to the plate, until they are collected.
function GoalControls.leadToPrize()
	Way.guide(ctx, "Plate", {}, function()
		return GoalControls.prize() == nil
	end)
end

-- The biome that who can rebirth should open before (GoalRules.biomeFirst), and how much of its price they have.
function GoalControls.biomeFirst(): Goal.GoalView?
	if done == nil or GoalControls.rebirthProgress() ~= 1 then
		return nil
	end
	local known = facts(ctx.ProgressControls.speed())
	local goal = GoalRules.biomeFirst(known)
	if goal == nil then
		return nil
	end
	local have, need = GoalRules.progress(goal, known, tally)
	return {
		number = 0,
		goal = goal,
		have = have,
		need = need,
		isMet = false,
		reward = 0,
		giant = nil,
	}
end

-- Shows the way to where that biome is opened, until it is open or out of reach.
function GoalControls.leadToBiome()
	Way.guide(ctx, "Biomes", {}, function()
		return GoalControls.biomeFirst() == nil
	end)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.GoalControlsController = GoalControls

return controller
