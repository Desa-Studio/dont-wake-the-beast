--!strict
-- Tests for the Dream Bed in the profile (spec 010, P): when its beast wakes up and how many dreams ended. A broken
-- value is mended and never keeps a player out, nor takes a beast from them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local newest = require(ReplicatedStorage.Tests.fixtures.ProfileV9)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local WAKES_AT = 1765530000

describe("ProfileRules.migrate and the Dream Bed", function()
	it("keeps the beast asleep until its hour, and the dreams done", function()
		local saved = newest()
		saved.beasts[1].wakesAt = WAKES_AT
		saved.dreamsDone = 4

		local profile, mended = ProfileRules.migrate(saved)

		expect(profile.beasts[1].wakesAt).toBe(WAKES_AT)
		expect(profile.dreamsDone).toBe(4)
		expect(mended).toEqual({})
	end)

	it("wakes up, as it was, a beast whose hour is broken", function()
		-- Reason: the cases mix the types a broken save could hold.
		local BROKEN: { any } = { "tomorrow", -5, 0 / 0, math.huge, {}, true }
		for _, broken in BROKEN do
			local saved = newest()
			saved.beasts[1].wakesAt = broken

			local profile, mended = ProfileRules.migrate(saved)

			expect(profile.beasts).toEqual(newest().beasts)
			expect(mended).toEqual({ "beasts[1].wakesAt" })
		end
	end)

	it("starts the count of dreams again when it is broken", function()
		local BROKEN: { any } = { "many", -1, 2.5, 0 / 0, {} }
		for _, broken in BROKEN do
			local saved = newest()
			saved.dreamsDone = broken

			local profile, mended = ProfileRules.migrate(saved)

			expect(profile.dreamsDone).toBe(0)
			expect(mended).toEqual({ "dreamsDone" })
		end
	end)
end)
