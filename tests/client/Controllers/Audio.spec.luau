--!strict
-- Tests for Audio: one AudioPlayer per sound, wired to the device output, played on the trip's
-- events; a sound without an asset id stays silent.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- Asset ids for the test only; nothing has to load for a player to start playing.
local SOUNDS = { Bump = "rbxassetid://9118823101", Tantrum = "rbxassetid://9118823102" }
local BUMP = { kind = "bump", hazard = "pothole" }

local harness: ClientHarness.Harness

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- Every AudioPlayer Audio made, by name.
local function players(): { [string]: AudioPlayer }
	local found = {}
	for _, instance in harness.viewRoot:GetDescendants() do
		if instance:IsA("AudioPlayer") then
			found[instance.Name] = instance
		end
	end
	return found
end

-- Whether a Wire carries `player` to an AudioDeviceOutput.
local function wiredOut(player: AudioPlayer): boolean
	for _, instance in harness.viewRoot:GetDescendants() do
		if instance:IsA("Wire") and instance.SourceInstance == player then
			local target = instance.TargetInstance
			return target ~= nil and target:IsA("AudioDeviceOutput")
		end
	end
	return false
end

describe("Audio", function()
	it("plays the bump sound on a bump notice through one AudioPlayer per sound", function()
		harness.sounds = SOUNDS
		ClientHarness.boot(harness)

		ClientHarness.notice(harness, BUMP)
		ClientHarness.notice(harness, BUMP)

		local made = players()
		expect(made.Bump.IsPlaying).toBe(true)
		expect(made.Tantrum.IsPlaying).toBe(false)
		expect(wiredOut(made.Bump)).toBe(true)
		expect(made.Bump.Asset).toBe(SOUNDS.Bump)
		expect(#harness.viewRoot:QueryDescendants("AudioPlayer")).toBe(2)
	end)

	it("stays silent and warns once when a sound has no asset id", function()
		harness.sounds = { Bump = "", Tantrum = SOUNDS.Tantrum }
		local Log = require(ReplicatedStorage.Shared.Infra.Log)
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)
		ClientHarness.boot(harness)

		ClientHarness.notice(harness, BUMP)
		ClientHarness.notice(harness, BUMP)

		expect(players().Bump).toBeNil()
		expect(warn).toHaveBeenCalledTimes(1)
	end)
end)
