--!strict
-- Hand-made Trip for the specs of services that only read what a player carries and cancel trips,
-- such as Movement: a test says what each player carries, and the fake remembers every cancel.
-- The harness takes it in `options.modules` in place of Trip.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)

type Session = Context.Session
type Load = TripTypes.Load

export type Protection = { session: Session, beastId: string? }

export type FakeTrip = Context.TripService & {
	-- What the player of `session` carries from now on; nil, or no call, is nothing.
	setLoad: (session: Session, load: Load?) -> (),
	-- From now on `loadOf` throws for `session`, as a bug in Trip would.
	breakLoad: (session: Session) -> (),
	-- Every session whose trip was cancelled, in order.
	cancelled: { Session },
	-- Every call to `setEscapeProtection`, in order.
	protections: { Protection },
}

-- The id the fake gives the one beast of a player it says carries something.
local CARGO_ID = "fake-cargo"
local EMPTY: Load = table.freeze({ weight = 0, restless = false })

local FakeTrip = {}

-- What the fake answers whatever a test does.
local function nothing() end

local function no(_session: Session): boolean
	return false
end

local function nobody(_beastId: string): boolean
	return false
end

local function noMeters(_session: Session): { TripTypes.TripBeast }
	return {}
end

local function noHold(_session: Session, _cause: string, _on: boolean) end

local function noCharges(_session: Session): number
	return 0
end

-- A Trip in which nobody carries anything until a test says so. As in Trip, what `cancel` ends disappears.
function FakeTrip.new(): FakeTrip
	local loads: { [Session]: Load }, broken: { [Session]: true } = {}, {}
	local cancelled: { Session }, protections: { Protection } = {}, {}
	return {
		name = "Trip",
		init = nothing,
		start = nothing,
		cancelled = cancelled,
		protections = protections,
		setLoad = function(session: Session, load: Load?)
			loads[session] = load
		end,
		breakLoad = function(session: Session)
			broken[session] = true
		end,
		cargoOf = function(session: Session): { string }
			return if loads[session] then { CARGO_ID } else {}
		end,
		countOf = function(session: Session): number
			return if loads[session] then 1 else 0
		end,
		cancel = function(session: Session)
			table.insert(cancelled, session)
			loads[session] = nil
		end,
		loadOf = function(session: Session): Load
			if broken[session] then
				error(`the load of user {session.userId} cannot be read`)
			end
			return loads[session] or EMPTY
		end,
		metersOf = noMeters,
		calmChargesOf = noCharges,
		setEscapeProtection = function(session: Session, beastId: string?)
			table.insert(protections, { session = session, beastId = beastId })
		end,
		hold = noHold,
		holdsCage = no,
		isEscaping = no,
		rescue = no,
		refillCalm = no,
		bringHome = no,
		isCapturing = nobody,
		BeastLoaded = Signal.new() :: Packages.Signal<Session, string>,
		BeastDelivered = Signal.new() :: Packages.Signal<Session, string>,
		BeastEscaped = Signal.new() :: Packages.Signal<Session, string>,
		TripStarted = Signal.new() :: Packages.Signal<Session>,
		TripEnded = Signal.new() :: Packages.Signal<Session, TripTypes.EndReason, number>,
	}
end

return FakeTrip
