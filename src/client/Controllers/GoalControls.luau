--!strict
-- GoalControls: what the player is asked to do once the tutorial is over and how much of the next rebirth
-- they have (spec 006). The server says only how many goals were collected, under the state key `goals`;
-- how far the player is comes from what the other controllers already know, by the rules the server pays
-- with. A claim is a request (Infra/Requests), one for each goal.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Requests = require(ReplicatedStorage.Shared.Infra.Requests)
local GoalRules = require(ReplicatedStorage.Shared.Rules.GoalRules)
local RebirthRules = require(ReplicatedStorage.Shared.Rules.RebirthRules)
local StandRules = require(ReplicatedStorage.Shared.Rules.StandRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Goal = require(ReplicatedStorage.Shared.Types.Goal)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Tutorial = require(ReplicatedStorage.Shared.Types.Tutorial)
local OwnPlot = require(script.Parent.Parent.UI.OwnPlot)

type ClientContext = ClientContext.ClientContext

local SCOPE = "GoalControls"
local KEY = "goals"
-- How often, at most, the Speed that training makes is news.
local TRAINING_SECONDS = 0.25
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
-- What the player asked for, by goal, and the last goal this client heard was paid.
local requests: Requests.Requests
local paid = 0
local lastLook = 0

local function tell()
	changed:Fire()
end

local function onGoals(value: unknown)
	if value == nil then
		done = nil
	elseif type(value) == "number" and value >= 0 and value % 1 == 0 then
		done = value
	else
		Log.warn(SCOPE, "ignored a goals state that is not a whole number of 0 or more")
		return
	end
	tell()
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
	}
end

-- Tells that the Speed grew, a few times a second while the player trains.
local function followTraining()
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
		debug.profileend()
	end)
end

-- Stores dependencies. Must not yield.
function GoalControls.init(context: ClientContext)
	ctx = context
	requests = Requests.new(context, changed, refused)
end

-- Follows the state key `goals`, from what already arrived, and all that a goal or a rebirth counts.
function GoalControls.start()
	connections:Connect(ctx.ClientState.changed(KEY), onGoals)
	connections:Connect(ctx.EconomyControls.PenChanged, tell)
	connections:Connect(ctx.EconomyControls.RateChanged, tell)
	connections:Connect(ctx.EconomyControls.UpgradesChanged, tell)
	connections:Connect(ctx.EconomyControls.CoinsChanged, tell)
	connections:Connect(ctx.ProgressControls.SpeedChanged, tell)
	connections:Connect(ctx.ProgressControls.TrainingChanged, tell)
	connections:Connect(ctx.ProgressControls.RebirthsChanged, tell)
	connections:Connect(ctx.BiomeControls.Changed, tell)
	connections:Connect(ctx.CollectionControls.Changed, tell)
	followTraining()
	onGoals(ctx.ClientState.get(KEY))
end

-- The goal in course, or nil in the tutorial and once all are done.
function GoalControls.view(): Goal.GoalView?
	local goal = if done then GoalRules.at(done) else nil
	if done == nil or goal == nil then
		return nil
	end
	local uncollected = ctx.EconomyControls.uncollected()
	return {
		number = done + 1,
		goal = goal,
		have = GoalRules.have(goal, facts(speedNow())),
		-- Only with the Speed the server credited, once a second: it would refuse a claim before.
		isMet = GoalRules.isMet(goal, facts(ctx.ProgressControls.speed())),
		reward = GoalRules.reward(if uncollected then uncollected.rate else 0),
	}
end

-- How much of the next rebirth the player has, from 0 to 1; nil in the tutorial and after the last one.
function GoalControls.rebirthProgress(): number?
	if done == nil then
		return nil
	end
	local rebirths = ctx.ProgressControls.rebirths()
	return RebirthRules.progress(rebirths, speedNow(), ctx.EconomyControls.coins())
end

-- Whether the claim of the goal in course waits. The answer and the state that moves on come apart, in
-- any order: a paid claim waits for the state.
function GoalControls.isClaiming(): boolean
	local number = if done then done + 1 else 0
	return number > 0 and (paid == number or requests:isWaiting(tostring(number)))
end

-- What the server answered to the claim of the goal `number`; a late answer that paid it counts too.
local function onAnswer(number: number, result: Context.ActionResult, isLate: boolean)
	if result.ok then
		paid = math.max(paid, number)
		tell()
	elseif not isLate and done == number - 1 then
		refused:Fire(result.code)
	end
end

-- Asks the server for the coins of the goal in course, if it is met and no claim of it waits.
function GoalControls.claim()
	local view = GoalControls.view()
	if view == nil or not view.isMet or GoalControls.isClaiming() then
		return
	end
	local number = view.number
	requests:ask(tostring(number), {
		action = "ClaimGoal",
		args = { goal = number },
		about = tostring(number),
		onAnswer = function(result: Context.ActionResult, isLate: boolean)
			onAnswer(number, result, isLate)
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

-- Shows the way to `place`. The window of a stand opens at once for who is beside its circle, where no arrow
-- shows, and for who pulls the cart, for whom the circle opens nothing (Controllers/Stands). The way goes
-- away once `isDone`.
local function guide(place: Goal.Place, wanted: Tutorial.Wanted, isDone: () -> boolean)
	if place ~= "Beast" and place ~= "Treadmill" then
		local cart = ctx.CartControls.view()
		if isBeside(place) or (cart and cart.mode == "out") then
			ctx.PanelControls.open(place)
			return
		end
	end
	ctx.TutorialView.leadTo(place, wanted, isDone)
end

-- Shows the way to where the goal in course is done, until it is met.
function GoalControls.lead()
	local view = GoalControls.view()
	if view then
		local goal, number = view.goal, view.number
		guide(goal.Place, { biome = goal.Biome, isEpic = goal.Kind == "epic" }, function()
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
