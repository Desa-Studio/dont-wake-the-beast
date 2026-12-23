--!strict
-- Tests for the beasts Audio lets the player hear: the snore of the nearest sleeping one, and the
-- tantrum of one that gets away awake.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Sounds = require(ReplicatedStorage.Shared.Config.Sounds)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local SoundSteps = require(ReplicatedStorage.Tests.client.SoundSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local REACH = BeastLook.SnoreHearDistance

local s: SoundSteps.Steps

beforeEach(function()
	jest.resetModules()
	s = SoundSteps.new()
	SoundSteps.boot(s)
end)

afterEach(function()
	SoundSteps.destroy(s)
end)

-- How loud the snore is now, as the table counts it: 0 when it does not play.
local function snore(): number
	ClientHarness.check(s.harness)
	local player = assert(SoundSteps.player(s, "Snore"), "expected the snore")
	return if player.IsPlaying then player.Volume / Sounds.Snore.Gain else 0
end

describe("Audio of a sleeping beast", function()
	it("snores louder the closer the beast", function()
		local body = assert(
			ClientHarness.beast(s.harness, "Sleeping", Vector3.new(REACH, 0, 0)).PrimaryPart,
			"expected a body"
		)
		expect(snore()).toBeCloseTo(0)
		body.Position = s.harness.here + Vector3.new(REACH / 2, 0, 0)
		expect(snore()).toBeCloseTo(0.25)
		body.Position = s.harness.here
		expect(snore()).toBeCloseTo(0.5)
		body.Position = s.harness.here + Vector3.new(REACH + 20, 0, 0)
		expect(snore()).toBe(0)
	end)

	it("measures from the character and not from the camera", function()
		s.harness.here += Vector3.new(0, 0, 30)
		ClientHarness.beast(s.harness, "Sleeping", Vector3.new(0, 0, -50))

		-- 20 studs from the character, 50 from the camera.
		expect(snore()).toBeCloseTo(0.25)
	end)

	it("snores for one beast only", function()
		ClientHarness.beast(s.harness, "Sleeping", Vector3.new(REACH / 2, 0, 0))
		ClientHarness.beast(s.harness, "Sleeping", Vector3.new(0, 0, REACH / 4))
		ClientHarness.beast(s.harness, "Sleeping", Vector3.new(0, 0, REACH / 2))

		expect(snore()).toBeCloseTo(0.375)
		expect(#s.harness.viewRoot:QueryDescendants("#Snore")).toBe(1)
	end)

	it("stops snoring when the beast is taken", function()
		local model = ClientHarness.beast(s.harness, "Sleeping", Vector3.new(4, 0, 0))
		expect(snore()).toBeGreaterThan(0)

		model:SetAttribute("State", "Carried")

		expect(snore()).toBe(0)
	end)
end)

describe("Audio of an escape", function()
	-- Whether the tantrum is heard for a carried beast `offset` studs away that `lostBy` lost.
	local function isHeard(offset: Vector3, lostBy: number): boolean
		s.harness.clock:advance(1)
		SoundSteps.quiet(s)
		SoundSteps.escape(s, offset, lostBy)
		return SoundSteps.isPlaying(s, "Tantrum")
	end

	it("plays the tantrum for one the player lost or one near the camera", function()
		local me = assert(s.ctx.deps.userId, "expected the local player")

		expect(isHeard(Vector3.new(500, 0, 0), me + 1)).toBe(false)
		expect(isHeard(Vector3.new(10, 0, 0), me + 1)).toBe(true)
		expect(isHeard(Vector3.new(-500, 0, 0), me)).toBe(true)
	end)
end)
