--!strict
-- Tests for Pillars: the light over a rare beast that sleeps is seen from anywhere, until somebody gets it
-- (spec 007, J4).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local WonderLooks = require(ReplicatedStorage.Shared.Config.WonderLooks)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.Controllers.Effects.WonderSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local PILLAR = "Pillar"
local OLD = 60

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local near: Vector3

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	near = harness.here + Vector3.new(100, 0, 0)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function show(...: { [string]: unknown })
	Steps.send(harness, { wonders = { ... } })
	Steps.wait(harness, 1)
end

-- The widest band of light of the pillar at `spot`.
local function widthOf(spot: BasePart): number
	local widest = 0
	for _, item in spot:GetDescendants() do
		if item:IsA("Beam") and item.Enabled then
			widest = math.max(widest, item.Width0)
		end
	end
	return widest
end

describe("Pillars", function()
	it("stand where each rare beast sleeps", function()
		show(Steps.wonder(harness, "a", "Crystal", near, OLD))

		local lit = Steps.lit(harness, PILLAR)
		expect(#lit).toBe(1)
		expect(Steps.apart(lit[1].Position, near) < 0.1).toBe(true)
	end)

	it("go when somebody gets the beast, and the next one uses the same light", function()
		show(Steps.wonder(harness, "a", "Crystal", near, OLD))
		local made = Steps.made(harness, "Beam")
		show()
		expect(Steps.lit(harness, PILLAR)).toEqual({})

		show(Steps.wonder(harness, "b", "Crystal", near, OLD))
		expect(#Steps.lit(harness, PILLAR)).toBe(1)
		expect(Steps.made(harness, "Beam")).toBe(made)
	end)

	it("are bigger the rarer the beast is", function()
		show(
			Steps.wonder(harness, "a", "Crystal", near, OLD),
			Steps.wonder(harness, "b", "Shadow", near + Vector3.new(0, 0, 50), OLD)
		)
		local widths: { [boolean]: number } = {}
		for _, spot in Steps.lit(harness, PILLAR) do
			widths[Steps.apart(spot.Position, near) < 1] = widthOf(spot)
		end
		expect(widths[false] > widths[true]).toBe(true)
	end)
end)

-- Whether the ring that comes before a Crystal shows.
local function closing(): boolean
	local effects = assert(harness.viewRoot:FindFirstChild("Effects"), "expected the effects")
	for _, spot in effects:GetChildren() do
		if spot.Name == "Arrival" then
			for _, item in spot:GetDescendants() do
				if item:IsA("HandleAdornment") and item.Visible then
					return true
				end
			end
		end
	end
	return false
end

describe("A Crystal that comes", function()
	it("bursts where it sleeps, but not one that was there already", function()
		show(Steps.wonder(harness, "a", "Crystal", near, OLD))
		expect(Steps.lit(harness, "CrystalBurst")).toEqual({})

		Steps.send(harness, { wonders = { Steps.wonder(harness, "b", "Crystal", near) } })
		-- First a ring closes on it, and then there is nothing for an instant.
		Steps.wait(harness, WonderLooks.Arrival.CloseSeconds / 2)
		expect(closing()).toBe(true)
		Steps.wait(
			harness,
			WonderLooks.Arrival.StrikeAt - WonderLooks.Arrival.CloseSeconds / 2 - 0.05
		)
		expect(Steps.lit(harness, "CrystalBurst")).toEqual({})
		expect(Steps.lit(harness, PILLAR)).toEqual({})
		Steps.wait(harness, 0.1)
		expect(#Steps.lit(harness, PILLAR)).toBe(1)
		local lit = Steps.lit(harness, "CrystalBurst")
		expect(#lit).toBe(1)
		expect(Steps.apart(lit[1].Position, near) < 0.1).toBe(true)
	end)
end)

describe("A Crystal that comes, in Low", function()
	it("has its pillar at the same time, with no ring that closes", function()
		ctx.Effects.setDetail("Low")
		show(Steps.wonder(harness, "a", "Crystal", near, OLD))
		Steps.send(harness, { wonders = { Steps.wonder(harness, "b", "Crystal", near) } })
		for _ = 1, 4 do
			Steps.wait(harness, WonderLooks.Arrival.StrikeAt / 5)
			expect(Steps.lit(harness, PILLAR)).toEqual({})
			expect(closing()).toBe(false)
		end
		Steps.wait(harness, 0.2)
		expect(#Steps.lit(harness, PILLAR)).toBe(1)
	end)
end)

describe("Pillars when there are too many", function()
	it("stand for the new one and the rarest before the nearest", function()
		local all = {
			Steps.wonder(harness, "new", "Crystal", harness.here + Vector3.new(0, 0, -900)),
			Steps.wonder(harness, "rare", "Shadow", harness.here + Vector3.new(0, 0, -800), OLD),
		}
		for index = 1, WonderLooks.MaxPillars do
			local at = harness.here + Vector3.new(20 * index, 0, 0)
			table.insert(all, Steps.wonder(harness, `b{index}`, "Crystal", at, OLD))
		end
		show(table.unpack(all))

		local lit, far = Steps.lit(harness, PILLAR), 0
		expect(#lit).toBe(WonderLooks.MaxPillars)
		for _, spot in lit do
			far += if spot.Position.Z < harness.here.Z - 200 then 1 else 0
		end
		expect(far).toBe(2)
	end)
end)

describe("Pillars far away", function()
	it("are drawn nearer and as much smaller, in the same place of the screen", function()
		local far = harness.here + Vector3.new(0, 0, -4 * WonderLooks.FarStuds)
		show(Steps.wonder(harness, "a", "Crystal", far, OLD))

		local spot = Steps.lit(harness, PILLAR)[1]
		local off, real = spot.Position - harness.here, Vector3.new(far.X, 0, far.Z) - harness.here
		expect(off.Magnitude <= WonderLooks.FarStuds + 1).toBe(true)
		expect(off.Unit:Dot(real.Unit) > 0.9999).toBe(true)
		-- A quarter of what it would measure there, where it is as wide as it gets.
		local whole = WonderLooks.Pillars.Crystal.Ribbons[1].Width * WonderLooks.MaxGrowth
		expect(math.abs(widthOf(spot) - whole / 4) < whole * 0.05).toBe(true)
	end)

	it("are never more than MaxPillars: the nearest ones", function()
		local all = {}
		for index = 1, WonderLooks.MaxPillars + 3 do
			local at = harness.here + Vector3.new(0, 0, -30 * index)
			table.insert(all, Steps.wonder(harness, `b{index}`, "Crystal", at, OLD))
		end
		show(table.unpack(all))

		local lit = Steps.lit(harness, PILLAR)
		expect(#lit).toBe(WonderLooks.MaxPillars)
		for _, spot in lit do
			local apart = Steps.apart(spot.Position, harness.here)
			expect(apart <= 30 * WonderLooks.MaxPillars + 1).toBe(true)
		end
	end)
end)

describe("Pillars in Low", function()
	it("keep their light with fewer bands", function()
		show(Steps.wonder(harness, "a", "Shadow", near, OLD))
		local function bands(): number
			local count = 0
			for _, item in Steps.lit(harness, PILLAR)[1]:GetDescendants() do
				count += if item:IsA("Beam") and item.Enabled then 1 else 0
			end
			return count
		end
		local whole = bands()

		ctx.Effects.setDetail("Low")
		Steps.wait(harness, 0.1)

		expect(bands() < whole).toBe(true)
		expect(bands() > 0).toBe(true)
	end)
end)
