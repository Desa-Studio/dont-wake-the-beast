--!strict
-- Calls: what the arrow leads to by itself, with nobody asking, for a player who does nothing else (R011-AK): a
-- giant that wakes up, while they get there in time; the coins the pen made while they were away, which are behind
-- who has just come in (spec 012, AX); the golden beast of the tutorial that still waits for who comes back another
-- day, and the one that a goal has near (spec 013); and the night peddler, once in a session, for who never bought anything from him and is not in a
-- biome. Who did not find them turned round in the plaza without knowing which way they were.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Peddler = require(ReplicatedStorage.Shared.Config.Peddler)
local GiantRules = require(ReplicatedStorage.Shared.Rules.GiantRules)
local PeddlerRules = require(ReplicatedStorage.Shared.Rules.PeddlerRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local OwnPlot = require(script.Parent.Parent.Parent.UI.OwnPlot)
local Lead = require(script.Parent.Lead)

type ClientContext = ClientContext.ClientContext

-- How long, in all, it leads to the peddler who does not go.
local PEDDLER_SECONDS = 60
-- And to the coins: who does not go by then does something else.
local PRIZE_SECONDS = 60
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

-- The one that the goal in course has near.
local function goalBeastAt(ctx: ClientContext): Vector3?
	local at = ctx.GoalControls.beastAt()
	return if at then Vector3.new(at.x, Lead.BeastLift, at.z) else nil
end

-- Whether the line asks for a first nap, which is done in a window: an arrow then would point elsewhere.
local function isNapAsked(ctx: ClientContext): boolean
	local view = ctx.GoalControls.view()
	return view ~= nil and view.goal.Kind == "nap" and not view.isMet
end

-- Not from a biome: who hunts there did not ask to be taken out of it.
local function peddlerAt(calls: Calls, ctx: ClientContext, here: Vector3): Vector3?
	local stock = ctx.PeddlerControls.stock()
	if stock == nil or not stock.isNew or calls.peddlerLeft <= 0 then
		return nil
	elseif isNapAsked(ctx) then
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

-- Goes on for `seconds` and returns where to lead now, or nil.
function Calls.step(calls: Calls, ctx: ClientContext, seconds: number): Vector3?
	calls.untilLook -= seconds
	if calls.isToPeddler then
		calls.peddlerLeft -= seconds
	elseif calls.isToPrize then
		calls.prizeLeft -= seconds
	end
	if calls.peddlerLeft > 0 and isWithPeddler(ctx) then
		calls.peddlerLeft, calls.untilLook = 0, 0
	end
	if calls.untilLook > 0 then
		return calls.target
	end
	calls.untilLook = LOOK_SECONDS
	local ownPosition = ctx.deps.ownPosition
	local here = if ownPosition then ownPosition() else nil
	calls.target, calls.isToPeddler, calls.isToPrize = nil, false, false
	if here and not isBusy(ctx) then
		calls.target = giantAt(calls, ctx, here)
		if calls.target == nil then
			calls.target = prizeAt(calls, ctx, here)
			calls.isToPrize = calls.target ~= nil
		end
		calls.target = calls.target or goldenAt(ctx) or goalBeastAt(ctx)
		if calls.target == nil then
			calls.target = peddlerAt(calls, ctx, here)
			calls.isToPeddler = calls.target ~= nil
		end
	end
	return calls.target
end

-- Forgets where it led: something else does now.
function Calls.stop(calls: Calls)
	calls.target, calls.isToPeddler, calls.isToPrize, calls.untilLook = nil, false, false, 0
end

return Calls
