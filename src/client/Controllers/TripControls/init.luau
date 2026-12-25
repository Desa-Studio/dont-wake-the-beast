--!strict
-- TripControls: what the trip HUD reads and asks for: the sleep bars of the cargo, the Calm and
-- its charges, Sprint and whom a Calm would help. It reads the trip state the server sends,
-- checks its shape, and turns the Sprint and Calm actions of Input into requests.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local DangerConfig = require(ReplicatedStorage.Shared.Config.Danger)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local CalmAsk = require(script.CalmAsk)
local HelpWaits = require(script.HelpWaits)

type ClientContext = ClientContext.ClientContext
type Signal<T...> = Packages.Signal<T...>

local SCOPE = "TripControls"
-- The fields of a bar of the trip state, and the type each must have.
local BAR_FIELDS: { [string]: string } =
	{ id = "string", species = "string", value = "number", at = "number", rate = "number" }
table.freeze(BAR_FIELDS)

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

local function onHelpPauses(value: unknown)
	HelpWaits.read(value)
	calmChargesChanged:Fire(charges)
end

local function onCalm(value: unknown)
	local isCalm, view = calmOf(value)
	if not isCalm then
		Log.warn(SCOPE, "ignored a calm state that is not a Calm in progress")
		return
	end
	CalmAsk.changed(calm, view)
	calm = view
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

-- Asks again for a Calm for who holds the button, while none goes on and there is still a beast to calm.
local function askHeld()
	local held = CalmAsk.held()
	if held == nil or calm then
		return
	end
	local target = held.target
	local isGone = if target then TripControls.helpPauseIn(target) > 0 else #cargo == 0
	if isGone or ctx.ShopControls.escape() then
		CalmAsk.letGo()
	else
		CalmAsk.repeatHeld()
	end
end

-- The one loop of the module, a few times per second: whom a Calm would help. A player whose
-- character died or left lets go of Sprint: the key may stay held, but nobody runs.
local function step(seconds: number)
	askHeld()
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

-- Tells why a Calm does not start, when that is worth telling and to a player who is alive.
local function tellCalmRefusal(code: string)
	local ownPosition = ctx.deps.ownPosition
	if not (ownPosition and ownPosition() == nil) then
		calmRefused:Fire(code)
	end
end

-- Stores dependencies and creates state. Must not yield.
function TripControls.init(context: ClientContext)
	ctx = context
	CalmAsk.init(context, tellCalmRefusal)
end

-- Follows the trip state and the Sprint and Calm actions, and starts the loop.
function TripControls.start()
	local state = ctx.ClientState
	connections:Connect(state.changed("trip"), onTrip)
	connections:Connect(state.changed("calmCharges"), onCharges)
	connections:Connect(state.changed("freeHelp"), onFreeHelp)
	connections:Connect(state.changed("helpPauses"), onHelpPauses)
	connections:Connect(state.changed("calm"), onCalm)
	connections:Connect(state.changed("helper"), onHelper)
	onTrip(state.get("trip"))
	onCharges(state.get("calmCharges"))
	onFreeHelp(state.get("freeHelp"))
	onHelpPauses(state.get("helpPauses"))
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
		elseif action == "Calm" then
			CalmAsk.letGo()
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

-- Seconds until the local player may help the player `userId` again, 0 when they may.
function TripControls.helpPauseIn(userId: number): number
	local serverTime = ctx.deps.serverTime
	return if serverTime then HelpWaits.left(userId, serverTime()) else 0
end

-- Whether the local player can help the player `userId`, or somebody, now: with the free one or with a charge.
function TripControls.canHelp(userId: number?): boolean
	local isPaused = userId ~= nil and TripControls.helpPauseIn(userId) > 0
	return not isPaused and (charges > 0 or TripControls.freeHelpIn() <= 0)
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
	local held = CalmAsk.held()
	return helpTarget or (held and held.target)
end

-- Who calms the beast of the local player now, or nil when no other player does.
function TripControls.helper(): TripTypes.HelperView?
	return helper
end

-- Whether a press is only what is left of the presses for a Calm that just ended well. With more than one beast
-- it is not while the lowest one may be in danger, as the HUD asks for that press (UI/Hud/Danger).
local function isTooSoon(): boolean
	local serverTime = ctx.deps.serverTime
	if serverTime == nil or not CalmAsk.isTooSoon() then
		return false
	end
	-- Reason: a TripBeast is a SleepState with a name; a list of one is not a list of the other.
	local lowest = SleepRules.lowest(cargo :: any, serverTime())
	return #cargo < 2
		or lowest == nil
		or SleepRules.meterAt(cargo[lowest], serverTime()) > DangerConfig.MostSleep
end

-- What the Calm action does: calms the own cargo, or, with empty arms, helps the nearest carrier (decision
-- D58). While a Calm goes on, and for a moment after it, it does nothing: who is scared presses many times, and
-- walking is what stops it.
-- The key and a dimmed button still fire the action: with nothing to calm, or in the escape window, when the
-- server takes no Calm, it asks for nothing, and with no charge, nor the free one to help with, it only says so.
function TripControls.beginCalm()
	local target = if #cargo > 0 then nil else helpTarget
	if calm then
		CalmAsk.hold(calm.targetUserId)
	elseif isTooSoon() or ctx.ShopControls.escape() or (#cargo == 0 and target == nil) then
		return
	elseif target and not TripControls.canHelp(target) then
		-- They only have to wait: the button knows for how long.
		tellCalmRefusal("help_wait")
	elseif target == nil and charges < 1 then
		tellCalmRefusal("no_charges")
	else
		CalmAsk.press(target)
	end
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.TripControlsController = TripControls

return controller
