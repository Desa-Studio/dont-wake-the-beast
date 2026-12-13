--!strict
-- Tests for RateLimiter: a burst per key that refills with the clock it is given.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local RateLimiter = require(ReplicatedStorage.Shared.Infra.RateLimiter)
local FakeClock = require(ReplicatedStorage.Tests.fakes.FakeClock)

local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local CAPACITY = 5
local WINDOW_SECONDS = 10

local clock: FakeClock.FakeClock
local limiter: RateLimiter.RateLimiter

-- Asks `count` times for `key` and returns how many calls were let through.
local function allowed(key: string, count: number): number
	local passed = 0
	for _ = 1, count do
		if limiter:allow(key) then
			passed += 1
		end
	end
	return passed
end

beforeEach(function()
	clock = FakeClock.new(1000)
	limiter = RateLimiter.new(CAPACITY, WINDOW_SECONDS, function()
		return clock:now()
	end)
end)

describe("RateLimiter", function()
	it("allows a burst up to capacity and then refuses", function()
		expect(allowed("ana", CAPACITY)).toBe(CAPACITY)

		expect(limiter:allow("ana")).toBe(false)
		expect(limiter:allow("ana")).toBe(false)
	end)

	it("refills over the window", function()
		allowed("ana", CAPACITY)

		-- A fifth of the window gives back a fifth of the capacity: one call.
		clock:advance(WINDOW_SECONDS / CAPACITY)
		expect(allowed("ana", 3)).toBe(1)

		clock:advance(WINDOW_SECONDS)
		expect(allowed("ana", CAPACITY + 3)).toBe(CAPACITY)
	end)

	it("never holds more than its capacity, however long the key was idle", function()
		clock:advance(WINDOW_SECONDS * 100)

		expect(allowed("ana", CAPACITY * 2)).toBe(CAPACITY)
	end)

	it("keeps the bucket of each key apart", function()
		allowed("ana", CAPACITY)

		expect(limiter:allow("ana")).toBe(false)
		expect(limiter:allow("luis")).toBe(true)
	end)

	it("gives a forgotten key a full bucket again", function()
		allowed("ana", CAPACITY)

		limiter:forget("ana")

		expect(allowed("ana", CAPACITY + 1)).toBe(CAPACITY)
	end)
end)

describe("RateLimiter.new", function()
	it("throws on a window of 0 seconds or a capacity below 1", function()
		local function now(): number
			return clock:now()
		end

		expect(function()
			RateLimiter.new(CAPACITY, 0, now)
		end).toThrow("window")
		expect(function()
			RateLimiter.new(0.5, WINDOW_SECONDS, now)
		end).toThrow("capacity")
		expect(function()
			RateLimiter.new(0, WINDOW_SECONDS, now)
		end).toThrow("capacity")
	end)
end)
