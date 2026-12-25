--!strict
-- TripControls: what the trip HUD reads and asks for: the sleep bars of the cargo, the Calm and
-- its charges, Sprint and whom a Calm would help. It reads the trip state the server sends,
-- checks its shape, and turns the Sprint and Calm actions of Input into requests.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Requests = require(ReplicatedStorage.Shared.Infra.Requests)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)

type ClientContext = ClientContext.ClientContext
type Signal<T...> = Packages.Signal<T...>

local SCOPE = "TripControls"
-- The fields of a bar of the trip state, and the type each must have.
local BAR_FIELDS: { [string]: string } =
	{ id = "string", species = "string", value = "number", at = "number", rate = "number" }
table.freeze(BAR_FIELDS)
-- The refusals of a Calm the player is not told about: one is going on already, or they pass on their own.
local QUIET: { [string]: boolean } = {
	busy = true,
	rate_limited = true,
	in_progress = true,
	not_ready = true,
}
table.freeze(QUIET)

local cargoChanged: Signal<{ TripTypes.TripBeast }> = Signal.new()
local calmChanged: Signal<TripTypes.CalmView?> = Signal.new()
local calmChargesChanged: Signal<number> = Signal.new()
local sprintChanged: Signal<boolean> = Signal.new()
local helpTargetChanged: Signal<number?> = Signal.new()
local helperChanged: Signal<TripTypes.HelperView?> = Signal.new()
local calmRefused: Signal<string> = Signal.new()

local TripControls = {}

TripControls.name = "TripControls"

-- Each fires with the new value when it changes.
TripControls.CargoChanged = cargoChanged
TripControls.CalmChanged = calmChanged
TripControls.CalmChargesChanged = calmChargesChanged
TripControls.SprintChanged = sprintChanged
TripControls.HelpTargetChanged = helpTargetChanged
TripControls.HelperChanged = helperChanged
-- Fires with why a Calm the player asked for does not start, when it is worth telling: the code of the
-- server's refusal, or no_charges without asking it.
TripControls.CalmRefused = calmRefused

local ctx: ClientContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
local cargo: { TripTypes.TripBeast } = {}
local charges = 0
-- When the next help that takes no charge is, in server time.
local freeHelpAt = 0
local calm: TripTypes.CalmView? = nil
local sprinting = false
local helpTarget: number? = nil
local helper: TripTypes.HelperView? = nil
-- Until when the last CalmStart waits, nil while none does, and how many were sent: only the last one's
-- answer counts.
local calmLimit: number? = nil
local calmsAsked = 0
-- Until when a press asks for no other Calm, in server time.
local calmAgainAt = 0
-- Seconds since the last look at whom a Calm would help.
local sinceCheck = 0

-- Whether `value` is a number the bars can be worked out with: not NaN and not infinite.
local function isFinite(value: unknown): boolean
	return type(value) == "number" and math.abs(value) < math.huge
end

-- Whether `value` is one bar of the trip state: a table with each field of its type, its numbers
-- finite.
local function isBar(value: unknown): boolean
	if type(value) ~= "table" then
		return false
	end
	-- Reason: the value crossed the wire; each field is checked before it is read.
	local fields = value :: { [string]: unknown }
	for field, kind in BAR_FIELDS do
		local read = fields[field]
		if type(read) ~= kind or (kind == "number" and not isFinite(read)) then
			return false
		end
	end
	return true
end

-- Reads the trip state as a list of bars, or returns nil when it is not one. No state is none.
local function barsOf(value: unknown): { TripTypes.TripBeast }?
	if value == nil then
		return {}
	end
	if type(value) ~= "table" then
		return nil
	end
	-- Reason: a list of tables, each checked by isBar before the list is kept.
	local list = value :: { unknown }
	for index, bar in list do
		if type(index) ~= "number" or not isBar(bar) then
			return nil
		end
	end
	-- Reason: every entry was checked to be a bar above.
	return value :: any
end

-- Reads the calm state as a Calm in progress. Returns whether it has that shape (nil is none).
local function calmOf(value: unknown): (boolean, TripTypes.CalmView?)
	if value == nil then
		return true, nil
	end
	if type(value) ~= "table" then
		return false, nil
	end
	-- Reason: the value crossed the wire; each field is checked before it is kept.
	local fields = value :: { [string]: unknown }
	local target = fields.targetUserId
	if type(fields.endsAt) ~= "number" or (target ~= nil and type(target) ~= "number") then
		return false, nil
	end
	-- Reason: endsAt is a number and targetUserId a number or nil, checked above.
	return true, value :: any
end

local function onTrip(value: unknown)
	local bars = barsOf(value)
	if bars == nil then
		Log.warn(SCOPE, "ignored a trip state that is not a list of bars")
		return
	end
	cargo = bars
	cargoChanged:Fire(bars)
end

local function onCharges(value: unknown)
	local count = if value == nil then 0 else value
	if type(count) ~= "number" then
		Log.warn(SCOPE, "ignored a calmCharges state that is not a number")
		return
	end
	if count ~= charges then
		charges = count
		calmChargesChanged:Fire(count)
	end
end

local function onFreeHelp(value: unknown)
	if value == nil then
		freeHelpAt = 0
	elseif isFinite(value) then
		-- Reason: isFinite says it is a number.
		freeHelpAt = value :: any
	else
		Log.warn(SCOPE, "ignored a freeHelp state that is not a number")
	end
	-- What the player may calm with changed: whoever looks at the charges looks at this one too.
	calmChargesChanged:Fire(charges)
end

local function onCalm(value: unknown)
	local isCalm, view = calmOf(value)
	if not isCalm then
		Log.warn(SCOPE, "ignored a calm state that is not a Calm in progress")
		return
	end
	local serverTime = ctx.deps.serverTime
	if calm and view == nil and serverTime and serverTime() >= calm.endsAt then
		-- It ended well. One the player walked away from ends before, and may begin again at once.
		calmAgainAt = serverTime() + TripConfig.CalmAgainSeconds
	end
	calm = view
	if view then
		-- It started: its answer brings nothing new, and the player may walk away from it and start another.
		calmLimit = nil
	end
	calmChanged:Fire(view)
end

local function onHelper(value: unknown)
	local view: TripTypes.HelperView? = nil
	if type(value) == "table" then
		-- Reason: the value crossed the wire; each field is checked before it is kept.
		local fields = value :: { [string]: unknown }
		local name, endsAt = fields.name, fields.endsAt
		if type(name) == "string" and type(endsAt) == "number" then
			view = { name = name, endsAt = endsAt }
		end
	end
	if value ~= nil and view == nil then
		Log.warn(SCOPE, "ignored a helper state that does not say who helps")
		return
	end
	helper = view
	helperChanged:Fire(view)
end

-- The nearest player other than the local one who carries a beast, within CalmDistance.
local function nearestCarrier(): number?
	local ownPosition, rootOf = ctx.deps.ownPosition, ctx.deps.rootOf
	local here = if ownPosition then ownPosition() else nil
	if here == nil or rootOf == nil then
		return nil
	end
	local nearest: number? = nil
	local best = TripConfig.CalmDistance
	for _, carrier in ctx.BeastView.carried() do
		local root = if carrier ~= ctx.deps.userId then rootOf(carrier) else nil
		local distance = if root then (root.Position - here).Magnitude else math.huge
		if distance <= best then
			nearest, best = carrier, distance
		end
	end
	return nearest
end

local function setSprint(on: boolean)
	if on == sprinting then
		return
	end
	sprinting = on
	sprintChanged:Fire(on)
	task.spawn(ctx.NetClient.request, "SprintSet", { on = on })
end

-- The one loop of the module, a few times per second: whom a Calm would help. A player whose
-- character died or left lets go of Sprint: the key may stay held, but nobody runs.
local function step(seconds: number)
	sinceCheck += seconds
	if sinceCheck < BeastLook.ViewCheckSeconds then
		return
	end
	sinceCheck = 0
	debug.profilebegin(SCOPE)
	local ownPosition = ctx.deps.ownPosition
	if ownPosition and ownPosition() == nil then
		setSprint(false)
	end
	local target = nearestCarrier()
	if target ~= helpTarget then
		helpTarget = target
		helpTargetChanged:Fire(target)
	end
	debug.profileend()
end

-- Stores dependencies and creates state. Must not yield.
function TripControls.init(context: ClientContext)
	ctx = context
end

-- Follows the trip state and the Sprint and Calm actions, and starts the loop.
function TripControls.start()
	local state = ctx.ClientState
	connections:Connect(state.changed("trip"), onTrip)
	connections:Connect(state.changed("calmCharges"), onCharges)
	connections:Connect(state.changed("freeHelp"), onFreeHelp)
	connections:Connect(state.changed("calm"), onCalm)
	connections:Connect(state.changed("helper"), onHelper)
	onTrip(state.get("trip"))
	onCharges(state.get("calmCharges"))
	onFreeHelp(state.get("freeHelp"))
	onCalm(state.get("calm"))
	onHelper(state.get("helper"))
	connections:Connect(ctx.Input.ActionBegan, function(action: ClientContext.GameAction)
		if action == "Sprint" then
			setSprint(true)
		elseif action == "Calm" and not ctx.GiantControls.takesPress() then
			TripControls.beginCalm()
		end
	end)
	connections:Connect(ctx.Input.ActionEnded, function(action: ClientContext.GameAction)
		if action == "Sprint" then
			setSprint(false)
		end
	end)
	local frame = ctx.deps.frame
	if frame then
		connections:Connect(frame, step)
	end
end

-- The sleep bar of each beast the local player carries.
function TripControls.cargo(): { TripTypes.TripBeast }
	return cargo
end

-- How many Calm charges the local player has left.
function TripControls.calmCharges(): number
	return charges
end

-- Seconds until the next help to another player that takes no charge, 0 when it is now.
function TripControls.freeHelpIn(): number
	local serverTime = ctx.deps.serverTime
	return if serverTime then math.max(0, freeHelpAt - serverTime()) else 0
end

-- Whether the local player can help somebody now: with the free one or with a charge.
function TripControls.canHelp(): boolean
	return charges > 0 or TripControls.freeHelpIn() <= 0
end

-- The Calm in progress, or nil when there is none.
function TripControls.calm(): TripTypes.CalmView?
	return calm
end

-- Whether the local player is sprinting.
function TripControls.sprinting(): boolean
	return sprinting
end

-- The UserId of the nearest other player who carries a beast within CalmDistance, or nil.
function TripControls.helpTarget(): number?
	return helpTarget
end

-- Who calms the beast of the local player now, or nil when no other player does.
function TripControls.helper(): TripTypes.HelperView?
	return helper
end

-- Tells why a Calm does not start, when that is worth telling and to a player who is alive.
local function tellCalmRefusal(code: string)
	local ownPosition = ctx.deps.ownPosition
	if not QUIET[code] and not (ownPosition and ownPosition() == nil) then
		calmRefused:Fire(code)
	end
end

-- Asks the server for a Calm of the cargo of `targetUserId`, or of the own one, in its own thread, unless
-- the last one still waits: the second tap of a double one comes before the Calm it started. An answer
-- that never comes does not lock it: after Requests.AnswerSeconds it may be asked for again, and a late
-- one says nothing. It does not go through Requests because the Calm in progress, which the state brings,
-- ends the wait too.
local function askCalm(targetUserId: number?)
	local clock = ctx.deps.clock or os.clock
	if calmLimit and clock() < calmLimit then
		return
	end
	calmsAsked += 1
	local turn, limit = calmsAsked, clock() + Requests.AnswerSeconds
	calmLimit = limit
	task.spawn(function()
		local result = ctx.NetClient.request("CalmStart", { targetUserId = targetUserId })
		if turn ~= calmsAsked or clock() >= limit then
			return
		end
		calmLimit = nil
		if not result.ok then
			tellCalmRefusal(result.code)
		end
	end)
end

-- What the Calm action does: calms the own cargo, or, with empty arms, helps the nearest carrier (decision
-- D58). While a Calm goes on, and for a moment after it, it does nothing: who is scared presses many times, and
-- walking is what stops it.
-- The key and a dimmed button still fire the action: with nothing to calm, or in the escape window, when the
-- server takes no Calm, it asks for nothing, and with no charge, nor the free one to help with, it only says so.
function TripControls.beginCalm()
	local target = if #cargo > 0 then nil else helpTarget
	local serverTime = ctx.deps.serverTime
	local isTooSoon = serverTime ~= nil and serverTime() < calmAgainAt
	if calm or isTooSoon or ctx.ShopControls.escape() or (#cargo == 0 and target == nil) then
		return
	elseif charges < 1 and not (target and TripControls.canHelp()) then
		tellCalmRefusal("no_charges")
	else
		askCalm(target)
	end
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.TripControlsController = TripControls

return controller
