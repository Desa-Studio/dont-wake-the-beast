--!strict
-- Tests for Omen: three seconds of the whole server when a Shadow comes, wherever each one is (spec 007,
-- J4), soft on who is sensitive to light and to motion.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local EffectLooks = require(ReplicatedStorage.Shared.Config.EffectLooks)
local WonderLooks = require(ReplicatedStorage.Shared.Config.WonderLooks)
local Wonders = require(ReplicatedStorage.Shared.Config.Wonders)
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
local BOLT, PILLAR = "Bolt", "Pillar"

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local humanoid: Humanoid
local place: Vector3
local lay: any

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	local gui = Instance.new("Folder")
	gui.Parent = harness.serverRoot
	harness.guiRoot = gui
	ctx = ClientHarness.boot(harness)
	lay = jest.spyOn(ctx.AmbienceView, "setLayer")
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

local function come(kind: string, ago: number?)
	Steps.send(harness, { wonders = { Steps.wonder(harness, "a", kind, place, ago) } })
end

-- How dark the place was told to be so far, in order, from 0 to 1.
local function shades(): { number }
	local found = {}
	for _, call in lay.mock.calls do
		if call[1] == "omen" then
			table.insert(found, call[3])
		end
	end
	return found
end

-- The darkest it gets while the whole omen goes by, and whether the camera shook.
local function watch(): (number, boolean)
	lay.mockClear()
	local shook = false
	for _ = 1, 40 do
		Steps.wait(harness, OMEN.Seconds / 40)
		shook = shook or humanoid.CameraOffset.Magnitude > 0
	end
	return math.max(0, table.unpack(shades())), shook
end

describe("Omen", function()
	it("darkens the place and gives the light back, both little by little", function()
		come("Shadow")
		local darkest, shook = watch()
		expect(darkest).toBe(1)
		expect(shook).toBe(true)

		Steps.wait(harness, 0.5)
		local before = 0
		for _, share in shades() do
			-- No flash for who is sensitive to them: the bolt itself lights nothing.
			expect(math.abs(share - before) < 0.05).toBe(true)
			before = share
		end
		expect(before).toBe(0)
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
		expect((watch())).toBe(0)

		Steps.send(harness, { wonders = {} })
		come("Shadow", Wonders.FreshSeconds + 1)
		expect((watch())).toBe(0)
		expect(#Steps.lit(harness, PILLAR)).toBe(1)
	end)
end)

describe("Omen near its bolt", function()
	it("flashes little: the ground of who stands there is dark, and is still seen", function()
		harness.ownPosition = place
		come("Shadow")
		local most = 0
		for _ = 1, 60 * OMEN.Seconds do
			Steps.wait(harness, 1 / 60)
			local gui = assert(harness.guiRoot, "expected the interface")
			local cover = gui:FindFirstChild("Cover", true) :: Frame
			most = math.max(most, if cover.Visible then 1 - cover.BackgroundTransparency else 0)
		end
		expect(most > 0).toBe(true)
		expect(most <= EffectLooks.Flash.Opacity / 2).toBe(true)
	end)
end)

describe("Omen when another Shadow comes meanwhile", function()
	it("stays dark, and leaves no ring of the first", function()
		come("Shadow")
		Steps.wait(harness, OMEN.StrikeAt + 0.4)
		lay.mockClear()
		local far = place + Vector3.new(80, 0, 0)
		Steps.send(harness, { wonders = { Steps.wonder(harness, "b", "Shadow", far) } })
		Steps.wait(harness, 0.2)
		for _, share in shades() do
			expect(share).toBe(1)
		end
		local effects = assert(harness.viewRoot:FindFirstChild("Effects"), "expected the effects")
		local wave = assert(effects:FindFirstChild("OmenWave"), "expected the wave")
		for _, item in wave:GetChildren() do
			expect(item:IsA("HandleAdornment") and item.Visible).toBe(false)
		end
	end)
end)

describe("Omen in Low", function()
	it("keeps the dark sky and the pillar, without shaking the camera", function()
		ctx.Effects.setDetail("Low")
		come("Shadow")
		local darkest, shook = watch()

		expect(darkest).toBe(1)
		expect(shook).toBe(false)
		expect(#Steps.lit(harness, PILLAR)).toBe(1)
	end)
end)
