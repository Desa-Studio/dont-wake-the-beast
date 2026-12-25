--!strict
-- Calls: what the arrow leads to by itself, with nobody asking, for a player who does nothing else (R011-AK): a
-- giant that wakes up, while they get there in time, and the night peddler, the first time he comes. Who did
-- not find them turned round in the plaza without knowing which way they were.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Peddler = require(ReplicatedStorage.Shared.Config.Peddler)
local GiantRules = require(ReplicatedStorage.Shared.Rules.GiantRules)
local PeddlerRules = require(ReplicatedStorage.Shared.Rules.PeddlerRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Lead = require(script.Parent.Lead)

type ClientContext = ClientContext.ClientContext

-- How long, in all, it leads to the peddler who does not go.
local PEDDLER_SECONDS = 60
local LOOK_SECONDS = 0.5

export type Calls = {
	untilLook: number,
	target: Vector3?,
	-- How long it still leads to the peddler; none once the player was with him.
	peddlerLeft: number,
	isToPeddler: boolean,
}

local Calls = {}

function Calls.new(): Calls
	return {
		untilLook = 0,
		target = nil,
		peddlerLeft = PEDDLER_SECONDS,
		isToPeddler = false,
	}
end

-- Whether the player is at something that an arrow would take them from.
local function isBusy(ctx: ClientContext): boolean
	return #ctx.TripControls.cargo() > 0
		or ctx.ProgressControls.training() ~= nil
		or ctx.PanelControls.current() ~= nil
end

local function giantAt(ctx: ClientContext, here: Vector3): Vector3?
	local giant = ctx.GiantControls.view()
	if giant == nil or not ctx.GiantControls.calls() or GiantRules.canCalm(giant.name, here) then
		return nil
	end
	return Lead.find(ctx, "Giant", { giant = giant.name })
end

local function peddlerAt(calls: Calls, ctx: ClientContext, here: Vector3): Vector3?
	local stock = ctx.PeddlerControls.stock()
	if stock == nil or not stock.isNew or calls.peddlerLeft <= 0 then
		return nil
	elseif PeddlerRules.inCircle({ x = here.X, z = here.Z }, false) then
		calls.peddlerLeft = 0
		return nil
	end
	local spot = Peddler.At + Peddler.Circle
	return Vector3.new(spot.X, Lead.Lift, spot.Y)
end

-- Goes on for `seconds` and returns where to lead now, or nil.
function Calls.step(calls: Calls, ctx: ClientContext, seconds: number): Vector3?
	calls.untilLook -= seconds
	if calls.isToPeddler then
		calls.peddlerLeft -= seconds
	end
	if calls.untilLook > 0 then
		return calls.target
	end
	calls.untilLook = LOOK_SECONDS
	local ownPosition = ctx.deps.ownPosition
	local here = if ownPosition then ownPosition() else nil
	calls.target, calls.isToPeddler = nil, false
	if here and not isBusy(ctx) then
		calls.target = giantAt(ctx, here)
		if calls.target == nil then
			calls.target = peddlerAt(calls, ctx, here)
			calls.isToPeddler = calls.target ~= nil
		end
	end
	return calls.target
end

-- Forgets where it led: something else does now.
function Calls.stop(calls: Calls)
	calls.target, calls.isToPeddler, calls.untilLook = nil, false, 0
end

return Calls
