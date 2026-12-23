--!strict
-- Tests for CameraShake: of two shakes at once the player feels the strong one, to its end.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)

local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local Effects = StarterPlayer.StarterPlayerScripts.Client.Controllers.Effects
local STRONG = { Seconds = 4, Studs = 3 }

local CameraShake: typeof(require(Effects.CameraShake))
local humanoid: Humanoid

beforeEach(function()
	jest.resetModules()
	CameraShake = require(Effects.CameraShake)
	humanoid = Instance.new("Humanoid")
end)

-- How far the camera is after `seconds` more.
local function after(seconds: number): number
	CameraShake.step(seconds, function()
		return humanoid
	end)
	return humanoid.CameraOffset.Magnitude
end

describe("CameraShake", function()
	it("does not let a weak shake cut a strong one short", function()
		CameraShake.start(humanoid, STRONG)
		after(BeastLook.ShakeSeconds / 4)

		CameraShake.start(humanoid)

		expect(after(0)).toBeGreaterThan(BeastLook.ShakeStuds)
		expect(after(BeastLook.ShakeSeconds)).toBeGreaterThan(0)
	end)

	it("starts over with a shake stronger than what is left", function()
		CameraShake.start(humanoid, STRONG)
		after(BeastLook.ShakeSeconds * 3.9)

		CameraShake.start(humanoid)

		expect(after(0)).toBeCloseTo(BeastLook.ShakeStuds, 1)
	end)
end)
