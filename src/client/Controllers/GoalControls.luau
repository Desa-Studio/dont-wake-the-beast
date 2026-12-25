--!strict
-- GoalControls: what the player is asked to do once the tutorial is over and how much of the next rebirth
-- they have (specs 006 and 009). The server says only which goals were collected and what the errand in
-- course counts, under the state keys `goals` and `goalTally`; how far the player is comes from what the
-- other controllers already know, by the rules the server pays with. A claim is a request (Infra/Requests),
-- one for each goal.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local Legendary = require(ReplicatedStorage.Shared.Config.Legendary)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Requests = require(ReplicatedStorage.Shared.Infra.Requests)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local DreamRules = require(ReplicatedStorage.Shared.Rules.DreamRules)
local ErrandRules = require(ReplicatedStorage.Shared.Rules.ErrandRules)
local GoalRules = require(ReplicatedStorage.Shared.Rules.GoalRules)
local HaulRules = require(ReplicatedStorage.Shared.Rules.HaulRules)
local RebirthRules = require(ReplicatedStorage.Shared.Rules.RebirthRules)
local StandRules = require(ReplicatedStorage.Shared.Rules.StandRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Goal = require(ReplicatedStorage.Shared.Types.Goal)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Tutorial = require(ReplicatedStorage.Shared.Types.Tutorial)
local OwnHaul = require(script.Parent.Parent.UI.OwnHaul)
local OwnPlot = require(script.Parent.Parent.UI.OwnPlot)
local HelpCalls = require(script.Parent.Parent.UI.World.HelpCalls)

type ClientContext = ClientContext.ClientContext

local SCOPE = "GoalControls"
local KEY, TALLY_KEY = "goals", "goalTally"
-- How often, at most, the Speed that training makes is news.
local TRAINING_SECONDS = 0.25
-- How often it looks for a beast with a mutation, while the goal of having one is left.
local LOOK_SECONDS = 1
local MUTANT: Tutorial.Wanted = table.freeze({ isMutant = true })
-- Nearer to the circle of a stand than this, the arrow and its trail no longer show (TutorialView).
local BESIDE_STUDS = 8

local changed: Packages.Signal<> = Signal.new()
local refused: Packages.Signal<string> = Signal.new()

local GoalControls = {}

GoalControls.name = "GoalControls"

-- Fires when the goal in course, how far the player is or the claim that waits may have changed.
GoalControls.Changed = changed
-- Fires with the code of the server's refusal of a claim.
GoalControls.Refused = refused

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

-- Whether the player gets a `species` home from the middle of the part of `biome` between `from` and `to`.
local function getsHome(species: string, biome: string, from: number, to: number): boolean
	local haul, strip = OwnHaul.of(ctx), WorldLayout.biome(biome)
	if haul == nil or not BeastRegistry.has(species) then
		return false
	end
	local depth = strip.start + (from + to) / 2 * strip.length
	return HaulRules.mark(haul, { species = species, at = { x = 0, z = -depth } }) ~= "heavy"
end

-- The Legendary that sleeps where the player may go, if they can get it home; nil without one.
local function legendary(): string?
	local waiting = ctx.BiomeControls.legendary()
	if done == nil or done < #Goals.List or waiting == nil then
		return nil
	elseif not ctx.BiomeControls.isOpen(waiting.biome) then
		return nil
	end
	local isWithin = getsHome(waiting.species, waiting.biome, Legendary.From, Legendary.To)
	return if isWithin then waiting.species else nil
end

-- The open biomes whose most common beasts the player can get home, of those a goal still asks for.
local function within(): { string }
	local found: { string } = {}
	if done == nil or done < #Goals.List then
		return found
	end
	for _, goal in Goals.Big do
		local name = goal.Biome
		local isLeft = goal.Kind == "beastOf" and not tally.big[goal.Id]
		if isLeft and name and ctx.BiomeControls.isOpen(name) then
			local band = Biomes[name].Species[1]
			if getsHome(band.species, name, band.from, band.to) then
				table.insert(found, name)
			end
		end
	end
	return found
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
		legendary = legendary(),
		within = within(),
		mutant = seesMutant,
		drank = GoalRules.drinkPaid(tally),
		helped = tally.big[Goals.Deeds.Helped] == true,
		tucked = tally.big[Goals.Deeds.Tucked] == true,
		canTuck = ctx.EconomyControls.bedState() == "ready"
			and DreamRules.anyGrows(ctx.EconomyControls.pen()),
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

-- Tells that the Speed grew, a few times a second while the player trains, and looks for mutations.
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
		debug.profileend()
	end)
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

-- Whether the player stands beside the circle of the stand of `panel`.
local function isBeside(panel: ClientContext.PanelName): boolean
	local plot, here = ctx.ClientState.get("plot"), OwnPlot.standing(ctx)
	local spot = if type(plot) == "number" then StandRules.spot(plot, panel) else nil
	if spot == nil or here == nil then
		return false
	end
	local center = spot.center
	return Vector2.new(here.x - center.x, here.z - center.z).Magnitude < BESIDE_STUDS
end

-- Shows the way to `place`. The window of the pen opens from anywhere; that of a stand opens at once for who is beside its circle, where no arrow
-- shows, and for who pulls the cart, for whom the circle opens nothing (Controllers/Stands). The way goes
-- away once `isDone`.
local function guide(place: Goal.Place, wanted: Tutorial.Wanted, isDone: () -> boolean)
	if place == "Pen" then
		ctx.PanelControls.open(place)
		return
	elseif place ~= "Beast" and place ~= "Treadmill" and place ~= "Giant" then
		local cart = ctx.CartControls.view()
		if isBeside(place) or (cart and cart.mode == "out") then
			ctx.PanelControls.open(place)
			return
		end
	end
	ctx.TutorialView.leadTo(place, wanted, isDone)
end

-- Which beasts, or which giant, will do for `view`.
local function wantedFor(view: Goal.GoalView): Tutorial.Wanted
	local goal = view.goal
	return {
		biome = goal.Biome,
		isEpic = goal.Kind == "epic",
		rarity = goal.Rarity,
		isMutant = if goal.Kind == "mutant" then true else nil,
		species = if goal.Kind == "legendary" then legendary() else nil,
		giant = view.giant,
	}
end

-- Shows the way to where the goal in course is done, until it is met.
function GoalControls.lead()
	local view = GoalControls.view()
	if view then
		local goal, number = view.goal, view.number
		guide(goal.Place, wantedFor(view), function()
			local now = GoalControls.view()
			return now == nil or now.number ~= number or now.isMet
		end)
	end
end

-- Shows the way to the rebirth, while the player can do it.
function GoalControls.leadToRebirth()
	guide("Rebirth", {}, function()
		return GoalControls.rebirthProgress() ~= 1
	end)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.GoalControlsController = GoalControls

return controller
