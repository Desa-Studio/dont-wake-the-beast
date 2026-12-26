--!strict
-- Calls: what the arrow leads to by itself, with nobody asking, for a player who does nothing else (R011-AK). First, the
-- coins the pen made while they were away, which are behind who has just come in (spec 012, AX), and then where the goal
-- of the line is done (spec 012, BK), or the golden beast of the tutorial that still waits for who comes back another
-- day, when any beast will do. Only while no goal sends the player anywhere: a giant that wakes up, while they get there
-- in time, and the night peddler, once in a session, for who never bought anything from him and is not in a biome. Who
-- did not find them turned round in the plaza without knowing which way they were.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Peddler = require(ReplicatedStorage.Shared.Config.Peddler)
local GiantRules = require(ReplicatedStorage.Shared.Rules.GiantRules)
local PeddlerRules = require(ReplicatedStorage.Shared.Rules.PeddlerRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Tutorial = require(ReplicatedStorage.Shared.Types.Tutorial)
local OwnPlot = require(script.Parent.Parent.Parent.UI.OwnPlot)
local Lead = require(script.Parent.Lead)

type ClientContext = ClientContext.ClientContext

-- How long, in all, it leads to the peddler who does not go.
local PEDDLER_SECONDS = 60
-- And to the coins: who does not go by then does something else.
local PRIZE_SECONDS = 60
-- And to a goal, for who did a rebirth: they know the way. A new player has it for as long as they need.
local GOAL_SECONDS = 60
local LOOK_SECONDS = 0.5

export type Calls = {
	untilLook: number,
	target: Vector3?,
	-- How long it still leads to the peddler; none once the player was with him.
	peddlerLeft: number,
	isToPeddler: boolean,
	-- The same for the coins.
	prizeLeft: number,
	isToPrize: boolean,
	-- The same for the goal `goal`.
	goalLeft: number,
	goal: string?,
	isToGoal: boolean,
	isToGiant: boolean,
	-- When the last giant the player got to began to stir: they know where it is.
	metGiant: number?,
}

local Calls = {}

function Calls.new(): Calls
	return {
		untilLook = 0,
		target = nil,
		peddlerLeft = PEDDLER_SECONDS,
		isToPeddler = false,
		prizeLeft = PRIZE_SECONDS,
		isToPrize = false,
		goalLeft = GOAL_SECONDS,
		goal = nil,
		isToGoal = false,
		isToGiant = false,
		metGiant = nil,
	}
end

-- Whether the player is at something that an arrow would take them from.
local function isBusy(ctx: ClientContext): boolean
	return #ctx.TripControls.cargo() > 0
		or ctx.ProgressControls.training() ~= nil
		or ctx.PanelControls.current() ~= nil
end

local function prizeAt(calls: Calls, ctx: ClientContext, here: Vector3): Vector3?
	if calls.prizeLeft <= 0 or WorldLayout.biomeAt(here.Z) ~= nil then
		return nil
	end
	return if ctx.GoalControls.prize() then Lead.find(ctx, "Plate", {}) else nil
end

local function giantAt(calls: Calls, ctx: ClientContext, here: Vector3): Vector3?
	local giant = ctx.GiantControls.view()
	if giant and GiantRules.canCalm(giant.name, here) then
		calls.metGiant = giant.stirsAt
	end
	if giant == nil or giant.stirsAt == calls.metGiant or not ctx.GiantControls.calls() then
		return nil
	end
	return Lead.find(ctx, "Giant", { giant = giant.name })
end

local function isFinite(value: unknown): boolean
	return type(value) == "number" and math.abs(value) < math.huge
end

-- The server says where it sleeps, and for how long.
local function goldenAt(ctx: ClientContext): Vector3?
	local value = ctx.ClientState.get("golden")
	if type(value) ~= "table" then
		return nil
	end
	-- Reason: the value crossed the wire; both fields are checked before they are used.
	local place = value :: { [string]: any }
	return if isFinite(place.x) and isFinite(place.z)
		then Vector3.new(place.x, Lead.BeastLift, place.z)
		else nil
end

-- Whether only some species will do. One with a mutation may be of any, as the golden one of the tutorial, and the pin of
-- the screen points at it.
local function isPicky(wanted: Tutorial.Wanted): boolean
	return wanted.rarity ~= nil
		or wanted.species ~= nil
		or wanted.biome ~= nil
		or wanted.isEpic == true
end

-- Where the goal is done. Not out of a biome for who knows the way home; and who looks there for any beast that will do
-- has the pin of Hud/BeastArrow.
local function goalAt(calls: Calls, ctx: ClientContext, here: Vector3): Vector3?
	local sending, view = ctx.GoalControls.sends(), ctx.GoalControls.view()
	if sending == nil or not sending.isGuided then
		return nil
	end
	local goal = `{sending.place} {if view then view.goal.Id else ""}`
	if goal ~= calls.goal then
		calls.goal, calls.goalLeft = goal, GOAL_SECONDS
	end
	local isHunting = WorldLayout.biomeAt(here.Z) ~= nil
	local isOut = sending.place == "Beast" or sending.place == "Giant"
	local knowsTheWay = ctx.ProgressControls.rebirths() > 0
	if knowsTheWay and (calls.goalLeft <= 0 or (isHunting and not isOut)) then
		return nil
	end
	local wanted = sending.wanted
	if isHunting and sending.place == "Beast" and not (wanted.spot or wanted.at) then
		local near = if isPicky(wanted) then Lead.nearestBeast(ctx, wanted) else nil
		return if near then Lead.beastPlace(near, wanted) else nil
	end
	return Lead.find(ctx, sending.place, wanted)
end

-- Whether the line has something for the player to do or to collect: nobody else calls them then.
local function isSent(ctx: ClientContext): boolean
	local view = ctx.GoalControls.view()
	return ctx.GoalControls.sends() ~= nil
		or ctx.GoalControls.prize() ~= nil
		or (view ~= nil and view.isMet)
end

-- What waits for them of the goals; nil for nothing.
local function lineAt(calls: Calls, ctx: ClientContext, here: Vector3): Vector3?
	local prize = prizeAt(calls, ctx, here)
	if prize then
		calls.isToPrize = true
		return prize
	end
	local sending = ctx.GoalControls.sends()
	local isAny = sending ~= nil and sending.place == "Beast" and not isPicky(sending.wanted)
	local golden = if isAny or not isSent(ctx) then goldenAt(ctx) else nil
	local goal = golden or goalAt(calls, ctx, here)
	calls.isToGoal = goal ~= nil and golden == nil
	return goal
end

-- Not from a biome: who hunts there did not ask to be taken out of it.
local function peddlerAt(calls: Calls, ctx: ClientContext, here: Vector3): Vector3?
	local stock = ctx.PeddlerControls.stock()
	if stock == nil or not stock.isNew or calls.peddlerLeft <= 0 then
		return nil
	elseif WorldLayout.biomeAt(here.Z) ~= nil then
		return nil
	end
	local spot = Peddler.At + Peddler.Circle
	return Vector3.new(spot.X, Lead.Lift, spot.Y)
end

-- Whether the player is with the peddler, whose window opens at once for who stops there.
local function isWithPeddler(ctx: ClientContext): boolean
	local at = OwnPlot.standing(ctx)
	return ctx.PanelControls.current() == "Peddler"
		or (at ~= nil and ctx.PeddlerControls.stock() ~= nil and PeddlerRules.inCircle(at, false))
end

-- Forgets where it led: something else does now.
function Calls.stop(calls: Calls)
	calls.target, calls.untilLook = nil, 0
	calls.isToPeddler, calls.isToPrize, calls.isToGoal = false, false, false
	calls.isToGiant = false
end

-- Goes on for `seconds` and returns where to lead now, or nil.
function Calls.step(calls: Calls, ctx: ClientContext, seconds: number): Vector3?
	calls.untilLook -= seconds
	if calls.isToPeddler then
		calls.peddlerLeft -= seconds
	elseif calls.isToPrize then
		calls.prizeLeft -= seconds
	elseif calls.isToGoal then
		calls.goalLeft -= seconds
	end
	if calls.peddlerLeft > 0 and isWithPeddler(ctx) then
		calls.peddlerLeft, calls.untilLook = 0, 0
	end
	if calls.untilLook > 0 then
		return calls.target
	end
	local ownPosition = ctx.deps.ownPosition
	local here = if ownPosition then ownPosition() else nil
	Calls.stop(calls)
	calls.untilLook = LOOK_SECONDS
	if here and not isBusy(ctx) then
		-- Asked even if it does not get the arrow: it learns which one the player went to.
		local giant = giantAt(calls, ctx, here)
		calls.target = lineAt(calls, ctx, here)
		if calls.target == nil and not isSent(ctx) then
			local peddler = if giant then nil else peddlerAt(calls, ctx, here)
			calls.target = giant or peddler
			calls.isToGiant, calls.isToPeddler = giant ~= nil, peddler ~= nil
		end
	end
	return calls.target
end

return Calls
