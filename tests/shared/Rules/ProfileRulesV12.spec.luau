--!strict
-- Tests for version 12 of the profile (spec 012, AL): whether the player wears the pajamas they earned. Who
-- never chose wears them, and a broken value puts them back on and never keeps a player out.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local RebirthRules = require(ReplicatedStorage.Shared.Rules.RebirthRules)
local profileV11 = require(ReplicatedStorage.Tests.fixtures.ProfileV11)
local profileV12 = require(ReplicatedStorage.Tests.fixtures.ProfileV12)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("ProfileRules.migrate from version 11 to 12", function()
	it("brings everything of a version 11 profile, with the pajamas on", function()
		local expected = profileV11()
		expected.version, expected.settings.pajamas = 12, true

		local profile, mended = ProfileRules.migrate(profileV11())

		expect(profile).toEqual(expected)
		expect(mended).toEqual({})
	end)

	it("changes nothing when it runs twice: who took them off keeps them off", function()
		local once = profileV12()
		once.version = 11

		expect((ProfileRules.migrate(once))).toEqual(profileV12())
	end)

	it("lets in a player whose settings are not a table", function()
		local saved = profileV11()
		saved.settings = "x"

		local profile, mended = ProfileRules.migrate(saved)

		expect(profile.settings.pajamas).toBe(true)
		expect(mended).toEqual({ "settings" })
	end)
end)

describe("ProfileRules.migrate from version 12", function()
	it("returns a profile of this version as it was saved", function()
		local profile, mended = ProfileRules.migrate(profileV12())

		expect(profile).toEqual(profileV12())
		expect(mended).toEqual({})
	end)

	it("puts the pajamas back on when the choice is broken", function()
		-- Reason: the cases mix the types a broken save could hold.
		local BROKEN: { any } = { "off", 0, {} }
		for _, broken in BROKEN do
			local saved = profileV12()
			saved.settings.pajamas = broken

			local profile, mended = ProfileRules.migrate(saved)

			expect(profile.settings.pajamas).toBe(true)
			expect(mended).toEqual({ "settings.pajamas" })
		end
	end)
end)

-- Spec 013: it is a setting that may be missing, and that means on; the profile stays in version 12.
describe("ProfileRules.migrate and the vibration", function()
	it("keeps what the player chose", function()
		local saved = profileV12()
		saved.settings.vibration = false

		local profile, mended = ProfileRules.migrate(saved)

		expect(profile.settings.vibration).toBe(false)
		expect(mended).toEqual({})
	end)

	it("forgets a broken choice and lets the player in", function()
		local saved = profileV12()
		saved.settings.vibration = "strong"

		local profile, mended = ProfileRules.migrate(saved)

		expect(profile).toEqual(profileV12())
		expect(mended).toEqual({ "settings.vibration" })
	end)
end)

describe("RebirthRules.apply with the pajamas off", function()
	it("leaves them off", function()
		local profile = ProfileRules.migrate(profileV12())
		profile.speed, profile.coins = 1e6, 1e9

		expect(RebirthRules.apply(profile, 1765000600).settings.pajamas).toBe(false)
	end)
end)
