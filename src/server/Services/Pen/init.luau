--!strict
-- Pen: the pen of each player, the coins its beasts make and the plate that collects them
-- (decisions D62, D63). Publishes PenChanged and Collected. Until R001-T037 fills it, it is a
-- skeleton: every pen is empty, holds PenStart beasts and makes no coins.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local EconomyConfig = require(ReplicatedStorage.Shared.Config.Economy)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Result = require(ReplicatedStorage.Shared.Types.Result)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Result<T> = Result.Result<T>
type Signal<T...> = Packages.Signal<T...>

local penChanged: Signal<Session> = Signal.new()
local collected: Signal<Session, number> = Signal.new()

local Pen = {}

Pen.name = "Pen"

-- Fires when the beasts of a pen or what they make change.
Pen.PenChanged = penChanged
-- Fires after a collect that moved coins, with how many.
Pen.Collected = collected

-- Stores dependencies and creates state. Must not yield. Throws without `deps.wallTime`: when the
-- pen was settled is saved in Unix time, and no other clock means the same on the next server.
function Pen.init(context: ServerContext)
	assert(context.deps.wallTime, "Pen needs deps.wallTime")
end

-- Connects events and starts loops.
function Pen.start() end

-- The beasts in the pen of `session`.
function Pen.entriesOf(_session: Session): { Economy.PenEntry }
	return {}
end

-- How many beasts the pen of `session` holds.
function Pen.capacityOf(_session: Session): number
	return EconomyConfig.PenStart
end

-- Puts `entry` in the pen of `session`; false, and no change, when it is full.
function Pen.admit(_session: Session, _entry: Economy.PenEntry): boolean
	return false
end

-- Sells the beast at `index` of the pen of `session` when it is `expected`; returns its price.
function Pen.sell(_session: Session, _index: number, _expected: Economy.PenEntry): Result<number>
	return Result.fail("not_ready")
end

-- Brings the coins on the pen of `session` up to now at the current rate.
function Pen.settle(_session: Session) end

-- The coins on the pen of `session` as a function of time.
function Pen.uncollectedOf(_session: Session): Economy.Uncollected
	return { value = 0, at = 0, rate = 0 }
end

-- Coins per second the pen of `session` makes now.
function Pen.rateOf(_session: Session): number
	return 0
end

-- Moves the whole coins on the pen of `session` to its balance and returns how many it moved.
function Pen.collect(_session: Session): number
	return 0
end

-- Adds `amount` coins to the coins on the pen of `session`.
function Pen.credit(_session: Session, _amount: number) end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.PenService = Pen

return service
