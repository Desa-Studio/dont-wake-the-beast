--!strict
-- GiantControls: the giant that wakes up, as this client knows it, and the press that calms it (spec 007,
-- G1). It checks the shape of the state key `giant`, works out what goes on now with Rules/GiantRules and
-- the clock shared with the server, and turns the Calm action into GiantCalm when nothing else waits for
-- that press. The server decides who calms it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Giant)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local GiantRules = require(ReplicatedStorage.Shared.Rules.GiantRules)
local MovementRules = require(ReplicatedStorage.Shared.Rules.MovementRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local GiantTypes = require(ReplicatedStorage.Shared.Types.Giant)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type ClientContext = ClientContext.ClientContext
type GiantView = GiantTypes.GiantView

local SCOPE = "GiantControls"
local KEY = "giant"
local ACTION = "GiantCalm"
-- The numbers a view needs, and those of its bar.
local NUMBERS = { "stirsAt", "wakesAt", "endsAt", "goal", "helped" }
table.freeze(NUMBERS)
local BAR_NUMBERS = { "value", "at", "rate" }
table.freeze(BAR_NUMBERS)
local ENDINGS: { [string]: boolean } = { Calmed = true, Sneezed = true }
table.freeze(ENDINGS)
-- The refusals the player is told about.
local TOLD: { [string]: boolean } = { too_far = true, carrying = true }
table.freeze(TOLD)

local changed: Packages.Signal<GiantView?> = Signal.new()
local refused: Packages.Signal<string> = Signal.new()

local GiantControls = {}

GiantControls.name = "GiantControls"
GiantControls.Changed = changed
GiantControls.Refused = refused

local ctx: ClientContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
local current: GiantView? = nil
-- When the giant that the player was late for began to stir, and that of the last one they got to; nil for none.
local lateFor: number?, thereFor: number? = nil, nil

local function now(): number
	local clock = ctx.deps.serverTime or ctx.deps.clock or os.clock
	return clock()
end

-- Whether each of `names` is a finite number in `fields`.
local function hasNumbers(fields: { [string]: unknown }, names: { string }): boolean
	for _, name in names do
		local value = fields[name]
		if type(value) ~= "number" or not (math.abs(value) < math.huge) then
			return false
		end
	end
	return true
end

-- Reads a giant that crossed the wire, or returns nil when it is not one this client can show.
local function viewOf(value: unknown): GiantView?
	if type(value) ~= "table" then
		return nil
	end
	-- Reason: the value crossed the wire; each field is checked before it is kept.
	local fields = value :: { [string]: unknown }
	local name, bar, ending = fields.name, fields.bar, fields.ending
	if type(name) ~= "string" or Config.Places[name] == nil or type(bar) ~= "table" then
		return nil
	elseif ending ~= nil and not (type(ending) == "string" and ENDINGS[ending]) then
		return nil
	end
	local isWhole = hasNumbers(fields, NUMBERS)
		and hasNumbers(bar :: { [string]: unknown }, BAR_NUMBERS)
		and (ending == nil or hasNumbers(fields, { "endedAt" }))
		and (fields.paid == nil or hasNumbers(fields, { "paid" }))
	local lasts = isWhole
		and (fields.goal :: number) > 0
		and (fields.endsAt :: number) > (fields.wakesAt :: number)
	-- Reason: every field was checked above.
	return if lasts then value :: any else nil
end

local function onState(value: unknown)
	local view = viewOf(value)
	if value ~= nil and view == nil then
		Log.warn(SCOPE, "ignored a giant that does not have the shape of one")
	end
	if view ~= current then
		current = view
		changed:Fire(view)
	end
end

-- Asks the server to begin, in its own thread.
local function ask()
	task.spawn(function()
		local result = ctx.NetClient.request(ACTION, { on = true })
		if not result.ok and TOLD[result.code] then
			refused:Fire(result.code)
		end
	end)
end

-- Stores dependencies and creates state. Must not yield.
function GiantControls.init(context: ClientContext)
	ctx = context
end

-- Follows the giant and the Calm action.
function GiantControls.start()
	connections:Connect(ctx.ClientState.changed(KEY), onState)
	onState(ctx.ClientState.get(KEY))
	connections:Connect(ctx.Input.ActionBegan, function(action: ClientContext.GameAction)
		if action == "Calm" and GiantControls.takesPress() then
			GiantControls.press()
		end
	end)
end

-- The giant that wakes up, as the server last said, or nil.
function GiantControls.view(): GiantView?
	return current
end

-- What it does now, or nil without one.
function GiantControls.stage(): GiantTypes.Stage?
	return if current then GiantRules.stageOf(current, now()) else nil
end

-- How much of the calm it needs it has now, from 0 to 1.
function GiantControls.calmShare(): number
	return if current then GiantRules.calmAt(current.bar, current.goal, now()) / current.goal else 0
end

-- For how many seconds this player helped, up to now.
function GiantControls.helped(): number
	if current == nil then
		return 0
	end
	local since = if GiantControls.calming() then math.max(0, now() - current.bar.at) else 0
	return current.helped + since
end

-- How open its eye is now, from 0 to 1.
function GiantControls.eyeOpen(): number
	return if current then GiantRules.eyeOpen(current, now()) else 0
end

-- Whether the player is told to go to it (Types/Giant).
function GiantControls.calls(): boolean
	local giant = current
	if giant == nil or giant.ending then
		return false
	end
	local ownPosition = ctx.deps.ownPosition
	local here = if ownPosition then ownPosition() else nil
	local isAwake = GiantControls.stage() == "Waking"
	if here and isAwake and GiantRules.canCalm(giant.name, here) then
		thereFor = giant.stirsAt
	end
	if thereFor == giant.stirsAt then
		return true
	elseif here == nil or #ctx.TripControls.cargo() > 0 then
		-- They cannot go now: what they are in time for is known when they can.
		return lateFor ~= giant.stirsAt
	elseif lateFor == giant.stirsAt then
		return false
	end
	local walkSpeed = MovementRules.walkSpeed(ctx.ProgressControls.speed())
	local seconds = GiantRules.secondsTo(giant.name, here, walkSpeed)
	if not GiantRules.isWorthGoing(giant, now(), seconds) then
		lateFor = giant.stirsAt
		return false
	end
	return true
end

-- Whether this player calms it now.
function GiantControls.calming(): boolean
	return current ~= nil and current.calming
end

-- Whether pressing Calm now calms it.
function GiantControls.offers(): boolean
	local ownPosition = ctx.deps.ownPosition
	local position = if ownPosition then ownPosition() else nil
	if current == nil or position == nil or GiantControls.stage() ~= "Waking" then
		return false
	end
	local trip = ctx.TripControls
	-- That press is for the beast in the arms, or for who carries one beside this player, with a charge: the free
	-- help of the minute does not take it from the giant.
	local mayHelp = trip.helpTarget() ~= nil and trip.calmCharges() > 0
	local isFree = #trip.cargo() == 0 and not mayHelp and trip.calm() == nil
	return isFree and GiantRules.canCalm(current.name, position)
end

-- Whether a press of Calm now is for it, and for nobody else: while the player calms it, all of them are.
function GiantControls.takesPress(): boolean
	return GiantControls.calming() or GiantControls.offers()
end

-- Begins to calm it. It never stops it: who is scared presses many times, and walking is what lets go. It
-- asks even while the player calms it, when the server changes nothing: who stepped aside may press before
-- this client hears that they let go.
function GiantControls.press()
	ask()
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.GiantControlsController = GiantControls

return controller
