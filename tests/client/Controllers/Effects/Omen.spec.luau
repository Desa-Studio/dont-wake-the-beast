--!strict
-- Tests for Omen: three seconds of the whole server when a Shadow comes, wherever each one is (spec 007,
-- J4), soft on who is sensitive to light and to motion.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local EffectLooks = require(ReplicatedStorage.Shared.Config.EffectLooks)
local Night = require(ReplicatedStorage.Shared.Config.Night)
local WonderLooks = require(ReplicatedStorage.Shared.Config.WonderLooks)
local Wonders = require(ReplicatedStorage.Shared.Config.Wonders)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.Controllers.Effects.WonderSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local OMEN = WonderLooks.Omen
local BOLT, PILLAR, GRADE = "Bolt", "Pillar", "OmenGrade"

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local humanoid: Humanoid
local place: Vector3

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.lighting = Lighting
	ctx = ClientHarness.boot(harness)
	local root = ClientHarness.character(harness, ctx.deps.userId :: number, harness.here)
	local character = Instance.new("Model")
	humanoid = Instance.new("Humanoid")
	humanoid.Parent = character
	character.Parent = harness.serverRoot
	root.Parent = character
	place = harness.here + Vector3.new(0, 0, -200)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function grade(): ColorCorrectionEffect
	local found = Lighting:FindFirstChild(GRADE)
	assert(found and found:IsA("ColorCorrectionEffect"), "expected the grade of the omen")
	return found
end

local function come(kind: string, ago: number?)
	Steps.send(harness, { wonders = { Steps.wonder(harness, "a", kind, place, ago) } })
end

-- The darkest and the brightest the picture gets while the whole omen goes by, and whether the camera shook.
local function watch(): (number, number, boolean)
	local low, high, shook = 0, -1, false
	for _ = 1, 40 do
		Steps.wait(harness, OMEN.Seconds / 40)
		local now = if grade().Enabled then grade().Brightness else 0
		low, high = math.min(low, now), math.max(high, now)
		shook = shook or humanoid.CameraOffset.Magnitude > 0
	end
	return low, high, shook
end

describe("Omen", function()
	it("darkens the sky, never brightens it, and gives it back", function()
		come("Shadow")
		local low, high, shook = watch()

		expect(low <= OMEN.Dark * 0.9).toBe(true)
		expect(high <= 0).toBe(true)
		expect(shook).toBe(true)
		Steps.wait(harness, 0.5)
		expect(grade().Enabled).toBe(false)
		expect(humanoid.CameraOffset).toEqual(Vector3.zero)
	end)

	it("strikes where the beast sleeps, and its pillar stands from then on", function()
		come("Shadow")
		Steps.wait(harness, OMEN.StrikeAt - 0.1)
		expect(Steps.lit(harness, BOLT)).toEqual({})
		expect(Steps.lit(harness, PILLAR)).toEqual({})

		Steps.wait(harness, 0.15)
		local bolt = Steps.lit(harness, BOLT)
		expect(#bolt > 3).toBe(true)
		local lowest = bolt[1]
		for _, part in bolt do
			lowest = if part.Position.Y < lowest.Position.Y then part else lowest
		end
		expect(Steps.apart(lowest.Position, place) < 80).toBe(true)

		Steps.wait(harness, OMEN.BoltSeconds + 0.1)
		expect(Steps.lit(harness, BOLT)).toEqual({})
		expect(#Steps.lit(harness, PILLAR)).toBe(1)
	end)
end)

describe("Omen and what was there", function()
	it("leaves no work for every frame once it is over", function()
		come("Shadow")
		-- Somebody gets it before the bolt.
		Steps.wait(harness, 0.5)
		Steps.send(harness, { wonders = {} })
		Steps.wait(harness, OMEN.Seconds)

		local all = jest.spyOn(ctx.WonderControls, "all")
		Steps.wait(harness, 1)
		expect(#all.mock.calls < 10).toBe(true)
	end)

	it("is for a Shadow alone, and not for one that was there before the player", function()
		come("Crystal")
		local low = watch()
		expect(low).toBe(0)

		Steps.send(harness, { wonders = {} })
		come("Shadow", Wonders.FreshSeconds + 1)
		low = watch()
		expect(low).toBe(0)
		expect(#Steps.lit(harness, PILLAR)).toBe(1)
	end)
end)

-- The most the picture brightens from one frame to the next while the bolt is seen, in shares of the dark.
local function sharpest(): number
	come("Shadow")
	Steps.wait(harness, OMEN.StrikeAt - 0.1)
	local most, before = 0, grade().Brightness / OMEN.Dark
	for _ = 1, math.ceil((OMEN.BoltSeconds + 0.2) * 60) do
		Steps.wait(harness, 1 / 60)
		local now = grade().Brightness / OMEN.Dark
		most, before = math.max(most, before - now), now
	end
	return most
end

describe("Omen and sensitive eyes", function()
	it("gives light back little by little, as a Flash does", function()
		local steps = EffectLooks.Flash.RiseSeconds * 60
		local most = sharpest()
		expect(most > 0).toBe(true)
		expect(most <= OMEN.Relief / steps + 0.02).toBe(true)
	end)

	it("gives none back in Low", function()
		ctx.Effects.setDetail("Low")
		expect(sharpest() < 0.001).toBe(true)
	end)
end)

describe("Omen at night", function()
	it("adds little to the dark there is already", function()
		come("Shadow")
		local byDay = watch()
		Steps.send(harness, { wonders = {} })
		local night = NightRules.at(harness.clock:now())
		harness.clock:advance(night.startsAt + Night.FallSeconds + 1 - harness.clock:now())
		Steps.wait(harness, 0.1)
		expect(ctx.NightControls.moment().phase).toBe("Deep")

		come("Shadow")
		local byNight = watch()
		expect(byNight < 0).toBe(true)
		expect(byNight >= byDay * OMEN.AtNight - 0.001).toBe(true)
	end)
end)

describe("Omen in Low", function()
	it("keeps the dark sky and the pillar, without shaking the camera", function()
		ctx.Effects.setDetail("Low")
		come("Shadow")
		local low, _, shook = watch()

		expect(low <= OMEN.Dark * 0.9).toBe(true)
		expect(shook).toBe(false)
		expect(#Steps.lit(harness, PILLAR)).toBe(1)
	end)
end)
