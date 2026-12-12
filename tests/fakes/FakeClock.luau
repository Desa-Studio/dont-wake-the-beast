--!strict
-- Hand-made clock for tests: time moves only when a test advances it.

local FakeClock = {}
FakeClock.__index = FakeClock

export type FakeClock = typeof(setmetatable({} :: { _now: number }, FakeClock))

-- Creates a clock that reads `start` seconds until advanced.
function FakeClock.new(start: number): FakeClock
	return setmetatable({ _now = start }, FakeClock)
end

-- Returns the current fake time in seconds.
function FakeClock.now(self: FakeClock): number
	return self._now
end

-- Moves the clock forward by `seconds`.
function FakeClock.advance(self: FakeClock, seconds: number): ()
	self._now += seconds
end

return FakeClock
