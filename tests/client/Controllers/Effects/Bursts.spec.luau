--!strict
-- Tests for the bursts of Effects: each thing worth celebrating shows once and where it happened,
-- from a reserve of four, and leaves nothing behind; and the flash of a rebirth stays soft and rare.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local EffectLooks = require(ReplicatedStorage.Shared.Config.EffectLooks)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.Controllers.Effects.EffectSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local root: BasePart

beforeEach(function()
	jest.resetModules()
	harness, ctx, root = Steps.boot()
	Steps.join()
end)

afterEach(Steps.destroy)

describe("Bursts", function()
	for _, case in Steps.CASES do
		it(`plays each burst where it happened: {case.name}`, function()
			local place = case.play()

			local spots = Steps.playing(case.name)
			expect(#spots).toBe(1)
			expect(Steps.near(spots[1].Position, place, case.studs)).toBe(true)
		end)

		it(`leaves nothing in the world when it is over: {case.name}`, function()
			case.play()
			expect(#Steps.shown() > 0).toBe(true)

			Steps.wait(EffectLooks.Bursts[case.name].Seconds + 0.1)

			expect(Steps.shown()).toEqual({})
		end)
	end
end)

describe("Bursts of the reserve", function()
	it("reuses its four of each", function()
		Steps.captureMany(10)
		expect(#Steps.made("Poof")).toBe(4)

		Steps.wait(EffectLooks.Bursts.Poof.Seconds + 0.1)
		Steps.capture(Vector3.new(0, -2, -6))
		expect(#Steps.made("Poof")).toBe(4)
		expect(#Steps.playing("Poof")).toBe(1)
	end)

	it("follows the player with the glow of an upgrade", function()
		Steps.send({ upgrades = Steps.levels(2) })
		Steps.frame()
		root.CFrame += Vector3.new(30, 0, 0)
		Steps.frame()

		expect(Steps.near(Steps.playing("Glow")[1].Position, root.Position, 4)).toBe(true)
	end)

	it("shows one glow for the marks of Speed passed at once", function()
		Steps.send({ speed = 20000 })
		Steps.frame()

		expect(#Steps.playing("Glow")).toBe(1)
	end)

	it("keeps playing where the player was when their character goes", function()
		Steps.send({ upgrades = Steps.levels(2) })
		Steps.frame()
		root:Destroy()
		harness.roots[ctx.deps.userId :: number] = nil
		Steps.frame()

		expect(#Steps.playing("Glow")).toBe(1)
		Steps.wait(1)
		expect(Steps.shown()).toEqual({})
	end)
end)

-- How opaque the flash is now, from 0 to 1.
local function flashNow(): number
	local flash = Steps.shown("GuiObject")[1]
	return if flash then 1 - (flash :: GuiObject).BackgroundTransparency else 0
end

describe("Bursts flash", function()
	it("never flashes twice in two seconds", function()
		Steps.send({ rebirths = 3 })
		Steps.wait(1)
		expect(flashNow()).toBe(0)

		Steps.send({ rebirths = 4 })
		local brightest = 0
		for _ = 1, 50 do
			Steps.frame()
			brightest = math.max(brightest, flashNow())
		end
		expect(brightest).toBe(0)

		Steps.wait(1)
		Steps.send({ rebirths = 5 })
		Steps.wait(0.2)
		expect(flashNow() > 0).toBe(true)
	end)

	it("never gets near a full white screen", function()
		Steps.send({ rebirths = 3 })
		local brightest = 0
		for _ = 1, 90 do
			Steps.frame()
			brightest = math.max(brightest, flashNow())
		end

		expect(brightest > 0.3).toBe(true)
		expect(brightest <= 0.4001).toBe(true)
		expect(flashNow()).toBe(0)
	end)
end)
