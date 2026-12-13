--!strict
-- Treadmill: the Speed each player trains on their own treadmill, as a function of time (decision
-- D71), and the Energy Drink (D72). The only module that writes `profile.speed` and
-- `profile.drinkUntil`; publishes when a player gets on or off as TrainingChanged. A skeleton
-- until R001-T048 fills the training: it reads the profile and trains nobody.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Signal<T...> = Packages.Signal<T...>

local trainingChanged: Signal<Session, boolean> = Signal.new()

local Treadmill = {}

Treadmill.name = "Treadmill"

-- Fires when the player gets on the treadmill (true) or off it (false).
Treadmill.TrainingChanged = trainingChanged

-- Stores dependencies and creates state. Must not yield.
function Treadmill.init(_context: ServerContext) end

-- Connects events and starts the loop that credits the Speed; R001-T048 fills it.
function Treadmill.start() end

-- The Speed the profile of `session` holds; 0 while the profile is not loaded.
function Treadmill.speedOf(session: Session): number
	local profile = session.profile
	return if profile then profile.speed else 0
end

-- The treadmill level of `session`, which is its number of rebirths (decision D10); 0 while the
-- profile is not loaded.
function Treadmill.levelOf(session: Session): number
	local profile = session.profile
	return if profile then profile.rebirths else 0
end

-- Whether the player of `session` is training. Nobody trains until R001-T048.
function Treadmill.isTraining(_session: Session): boolean
	return false
end

-- Sets the Speed of `session` to 0, as a rebirth does. Filled by R001-T048; until then it changes
-- nothing.
function Treadmill.resetSpeed(_session: Session) end

-- Adds `amount` Speed to `session`. Throws on an amount that is not a finite number above 0.
-- R001-T048 fills the adding; until then it only checks the amount.
function Treadmill.addSpeed(_session: Session, amount: number)
	if not (amount > 0 and amount < math.huge) then
		error(`Treadmill.addSpeed: the amount must be a finite number above 0, got {amount}`, 2)
	end
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.TreadmillService = Treadmill

return service
