--!strict
-- Night: the clock of the night for the server: which moment of it is now, by NightRules, and a signal
-- when it falls and when it dawns (spec 007, J1). While it lasts it holds the sleep bars of every trip;
-- the rest is for who hears it: Beasts brings the new beasts and Legendary its own. A trial may move its clock ahead, and then it
-- publishes the state key `nightShift`, which the clients add to theirs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Night)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local PeddlerRules = require(ReplicatedStorage.Shared.Rules.PeddlerRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local NightTypes = require(ReplicatedStorage.Shared.Types.Night)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Signal<T...> = Packages.Signal<T...>

local KEY = "nightShift"
-- What the night is called among what holds the bars of a trip.
local CAUSE = "night"

local fell: Signal<number> = Signal.new()
local dawned: Signal<number> = Signal.new()

local Night = {}

Night.name = "Night"

-- Fires when a night falls, with its number, and when it ends.
Night.Fell = fell
Night.Dawned = dawned

local ctx: ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
-- How many seconds the trials moved the clock ahead.
local shift = 0
-- The last nights that fell and that ended, as told.
local lastFell, lastDawned = 0, 0

-- The numbers of the last night that fell by `now` and of the last one that ended.
local function lastNights(now: number): (number, number)
	local index = math.floor(now / Config.EverySeconds)
	return index, if NightRules.isAsleep(now) then index - 1 else index
end

-- Holds the bars of the trip of `session` while it is night, and lets them go once it is not.
local function holdTrip(session: Session)
	-- A spec may boot the night without the trips.
	local trip: Context.TripService? = ctx.Trip
	if trip then
		trip.hold(session, CAUSE, Night.isAsleep())
	end
end

local function holdTrips()
	for _, session in ctx.PlayerSession.all() do
		holdTrip(session)
	end
end

-- Tells what happened since the last frame. Several nights at once, after a jump, count as the last one.
local function check()
	debug.profilebegin("Night")
	local fallen, ended = lastNights(Night.now())
	if fallen > lastFell then
		lastFell = fallen
		holdTrips()
		fell:Fire(fallen)
	end
	if ended > lastDawned then
		lastDawned = ended
		holdTrips()
		dawned:Fire(ended)
	end
	debug.profileend()
end

-- Tells the client of a ready `session` how far the clock moved, if it did.
local function publish(session: Session)
	if session.state == "ready" and shift > 0 then
		ctx.PlayerStateSync.set(session, KEY, shift)
	end
end

-- Stores dependencies and creates state. Must not yield.
function Night.init(context: ServerContext)
	ctx = context
end

-- Follows the clock from now on: the nights before the server started are told to nobody.
function Night.start()
	lastFell, lastDawned = lastNights(Night.now())
	connections:Connect(ctx.PlayerSession.SessionReady, function(session: Session)
		publish(session)
		holdTrip(session)
	end)
	connections:Connect(ctx.deps.frame, check)
end

-- Seconds of the clock of the night: the one the clients share plus the shift of a trial.
function Night.now(): number
	local serverTime = ctx.deps.serverTime
	return shift + if serverTime then serverTime() else ctx.deps.clock()
end

-- Whether it is night: no beast wakes up by itself.
function Night.isAsleep(): boolean
	return NightRules.isAsleep(Night.now())
end

-- What the chance of each mutation of a beast born now is multiplied by.
function Night.mutationFactor(): number
	return NightRules.mutationFactor(Night.now())
end

-- Moves the clock ahead to TrialLeadSeconds before the next night that is `kind`, or that brings a
-- Legendary or the peddler, and tells every client. The nights in between never happen: nobody hears of them.
function Night.jump(kind: NightTypes.Trial)
	local now = Night.now()
	local index = math.floor((now + Config.TrialLeadSeconds) / Config.EverySeconds) + 1
	while
		if kind == "Legendary"
			then not NightRules.bringsLegendary(index)
			elseif kind == "Peddler" then not PeddlerRules.comesWith(index)
			else NightRules.kindOf(index) ~= kind
	do
		index += 1
	end
	shift += index * Config.EverySeconds - Config.TrialLeadSeconds - now
	lastFell, lastDawned = lastNights(Night.now())
	holdTrips()
	for _, session in ctx.PlayerSession.all() do
		publish(session)
	end
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.NightService = Night

return service
