--!strict
-- Tests for CaptureRules: when a capture attempt is valid and how long it takes to hold.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local CaptureRules = require(ReplicatedStorage.Shared.Rules.CaptureRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

type State = Beast.State

local function input(overrides: { [string]: any }?): CaptureRules.CaptureInput
	local base = {
		distance = 8,
		freeSlots = 1,
		state = "Sleeping" :: State,
		noticedUntil = nil :: number?,
		now = 100,
		lostByMe = false,
	}
	if overrides then
		for key, value in overrides do
			-- Reason: test helper overrides arbitrary fields of the typed input.
			(base :: any)[key] = value
		end
	end
	return base
end

describe("CaptureRules.canCapture", function()
	it("allows a sleeping beast at 8 studs with a free slot", function()
		local ok, code = CaptureRules.canCapture(input())

		expect(ok).toBe(true)
		expect(code).toBeNil()
	end)

	it("refuses at 8.1 studs with too_far", function()
		local ok, code = CaptureRules.canCapture(input({ distance = 8.1 }))

		expect(ok).toBe(false)
		expect(code).toBe("too_far")
	end)

	it("refuses a distance that is not a number of studs with too_far", function()
		-- A position the server could not measure gives NaN, and NaN is not greater than anything.
		for _, distance in { 0 / 0, math.huge } do
			local ok, code = CaptureRules.canCapture(input({ distance = distance }))

			expect(ok).toBe(false)
			expect(code).toBe("too_far")
		end
	end)

	it("refuses with no free slot", function()
		local ok, code = CaptureRules.canCapture(input({ freeSlots = 0 }))

		expect(ok).toBe(false)
		expect(code).toBe("no_room")
	end)

	it("refuses a beast that disappeared with vanished: nobody else caught it", function()
		local ok, code = CaptureRules.canCapture(input({ state = "Gone" }))

		expect(ok).toBe(false)
		expect(code).toBe("vanished")
	end)

	it("refuses a Carried or Penned beast with not_available", function()
		for _, state in { "Carried", "Penned" } do
			local ok, code = CaptureRules.canCapture(input({ state = state }))

			expect(ok).toBe(false)
			expect(code).toBe("not_available")
		end
	end)
end)

describe("CaptureRules.canCapture timing and loss", function()
	it("refuses while now is before noticedUntil, and allows after", function()
		local early, earlyCode = CaptureRules.canCapture(input({ noticedUntil = 110, now = 109 }))
		local late = CaptureRules.canCapture(input({ noticedUntil = 110, now = 110 }))

		expect(early).toBe(false)
		expect(earlyCode).toBe("noticed")
		expect(late).toBe(true)
	end)

	it("refuses a loose beast to the player who lost it", function()
		local ok, code = CaptureRules.canCapture(input({ state = "Loose", lostByMe = true }))

		expect(ok).toBe(false)
		expect(code).toBe("lost_it")
	end)

	it("allows a loose beast to another player", function()
		local ok = CaptureRules.canCapture(input({ state = "Loose" }))

		expect(ok).toBe(true)
	end)
end)

describe("CaptureRules.holdSeconds", function()
	it("holdSeconds is 2 for Sleeping and 1.5 for Loose", function()
		expect(CaptureRules.holdSeconds("Sleeping")).toBe(2)
		expect(CaptureRules.holdSeconds("Loose")).toBe(1.5)
	end)

	it("holdSeconds is math.huge for a state that cannot be captured", function()
		for _, state: State in { "Carried", "Penned", "Gone" } :: { State } do
			expect(CaptureRules.holdSeconds(state)).toBe(math.huge)
		end
	end)
end)

-- The code of each attempt, fixing one more of what fails in the first one each time.
local function codesWhileFixing(): { string? }
	local fixes = {
		{ distance = 9, freeSlots = 0, state = "Penned", noticedUntil = 110, lostByMe = true },
		{ distance = 8 },
		{ freeSlots = 1 },
		{ state = "Loose" },
		{ noticedUntil = 100 },
		{ lostByMe = false },
	}
	local overrides: { [string]: any } = {}
	local codes: { string? } = {}
	for _, fix in fixes do
		for key, value in fix do
			overrides[key] = value
		end
		local _, code = CaptureRules.canCapture(input(overrides))
		table.insert(codes, code or "ok")
	end
	return codes
end

describe("CaptureRules.canCapture order", function()
	it("checks in the order too_far, no_room, not_available, noticed, lost_it", function()
		expect(codesWhileFixing()).toEqual({
			"too_far",
			"no_room",
			"not_available",
			"noticed",
			"lost_it",
			"ok",
		})
	end)
end)
