--!strict
-- Tests for the sound that says no (Audio): what refuses something plays it, and who has only to hold Capture longer
-- does not hear it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local SoundSteps = require(ReplicatedStorage.Tests.client.SoundSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local s: SoundSteps.Steps

beforeEach(function()
	jest.resetModules()
	s = SoundSteps.new()
end)

afterEach(function()
	SoundSteps.destroy(s)
end)

describe("Audio of a refusal", function()
	it("says no in every place that refuses something", function()
		local ctx = SoundSteps.boot(s)
		SoundSteps.join(s)
		local refusals: { [string]: { Fire: (self: any, code: string) -> () } } = {
			Giant = ctx.GiantControls.Refused,
			Gifts = ctx.GiftControls.Refused,
			Goals = ctx.GoalControls.Refused,
			Companion = ctx.CompanionControls.Refused,
		}
		for name, refused in refusals do
			s.harness.clock:advance(1)
			SoundSteps.quiet(s)
			refused:Fire("too_far")
			expect({ name, SoundSteps.playing(s) }).toEqual({ name, { "Refused" } })
		end
	end)

	it("does not say no to who only has to hold Capture longer", function()
		local ctx = SoundSteps.boot(s)
		SoundSteps.join(s)
		-- Reason: the context types this signal as one that is only listened to.
		local refused = ctx.Carry.CaptureRefused :: any
		SoundSteps.quiet(s)
		refused:Fire("too_soon", "beast-1")
		refused:Fire("no_capture", "beast-1")
		expect(SoundSteps.playing(s)).toEqual({})
		refused:Fire("noticed", "beast-1")
		expect(SoundSteps.playing(s)).toEqual({ "Refused" })
	end)

	it("says no to who taps a beast of a closed biome, which no hold catches", function()
		local ctx = SoundSteps.boot(s)
		SoundSteps.join(s)
		local model = ClientHarness.beast(s.harness, "Sleeping", Vector3.new(3, 0, 0))
		model:SetAttribute("Species", "swamp_common")
		ClientHarness.check(s.harness)
		SoundSteps.quiet(s)
		-- Reason: the context types this signal as one that is only listened to.
		local refused = ctx.Carry.CaptureRefused :: any
		refused:Fire("too_soon", model:GetAttribute("BeastId"))
		expect(SoundSteps.playing(s)).toEqual({ "Refused" })
	end)
end)
