--!strict
-- NightControls: the clock of the night on this client, by NightRules over the clock it shares with the
-- server, plus the shift of a trial, the state key `nightShift` (spec 007, J1), and whether there is a Golden Hour
-- every week, the key `goldenHour` (spec 012, AS). What draws the night and
-- what tells the player about it ask here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Night)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local GoldenHourRules = require(ReplicatedStorage.Shared.Rules.GoldenHourRules)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local GoldenHour = require(ReplicatedStorage.Shared.Types.GoldenHour)
local NightTypes = require(ReplicatedStorage.Shared.Types.Night)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type ClientContext = ClientContext.ClientContext
type Moment = NightTypes.Moment

local SCOPE = "NightControls"
local KEY = "nightShift"
local HOUR_KEY = "goldenHour"

local phaseChanged: Packages.Signal<Moment> = Signal.new()

local NightControls = {}

NightControls.name = "NightControls"

-- Fires with the moment in which a phase begins.
NightControls.PhaseChanged = phaseChanged

local ctx: ClientContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
local shift = 0
local hasHour = false
local moment: Moment = NightRules.at(0)

-- Seconds of the clock of the night.
local function now(): number
	local clock = ctx.deps.serverTime or ctx.deps.clock or os.clock
	return clock() + shift
end
NightControls.now = now

local function step()
	debug.profilebegin(SCOPE)
	local last = moment
	moment = NightRules.at(now(), hasHour)
	if moment.phase ~= last.phase or moment.index ~= last.index then
		phaseChanged:Fire(moment)
	end
	debug.profileend()
end

local function onShift(value: unknown)
	if value ~= nil and type(value) ~= "number" then
		Log.warn(SCOPE, "ignored a shift of the night that is not a number")
		return
	end
	shift = if type(value) == "number" then value else 0
end

local function onHour(value: unknown)
	hasHour = value == true
end

-- Stores dependencies and creates state. Must not yield.
function NightControls.init(context: ClientContext)
	ctx = context
end

-- Follows the shift of a trial, whether there is a Golden Hour and the frames.
function NightControls.start()
	connections:Connect(ctx.ClientState.changed(KEY), onShift)
	onShift(ctx.ClientState.get(KEY))
	connections:Connect(ctx.ClientState.changed(HOUR_KEY), onHour)
	onHour(ctx.ClientState.get(HOUR_KEY))
	moment = NightRules.at(now(), hasHour)
	local frame = ctx.deps.frame
	if frame then
		connections:Connect(frame, step)
	end
end

-- The moment of the night it is, as of the last frame.
function NightControls.moment(): Moment
	return moment
end

-- Seconds left to the start of the next night: once one starts, to the one after it.
function NightControls.toNight(): number
	local left = moment.startsAt - now()
	return if left > 0 then left else left + Config.EverySeconds
end

-- Seconds left to the dawn of the night there is or of the next one.
function NightControls.toDawn(): number
	return math.max(0, moment.endsAt - now())
end

-- Seconds left to the next dawn that brings a Legendary.
function NightControls.toLegendary(): number
	return math.max(0, NightRules.nextLegendaryAt(now()) - now())
end

-- Whether what is born now has the chances of a Golden Moon, or better.
function NightControls.isGolden(): boolean
	return NightRules.mutationFactor(now(), hasHour) > 1
end

-- What part of the Golden Hour it is; nil until the day before it, and always with none.
function NightControls.hourPhase(): GoldenHour.Phase?
	return if hasHour then GoldenHourRules.phaseAt(now()) else nil
end

-- Seconds left to the start of the next Golden Hour, or to the end of the one there is.
function NightControls.toHour(): number
	local at = now()
	local startsAt, endsAt = GoldenHourRules.spanOf(at)
	return if at < startsAt then startsAt - at else endsAt - at
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.NightControlsController = NightControls

return controller
