--!strict
-- Tests for TutorialView: the step of the tutorial in course, the arrow over where it takes the
-- player and the trail that leads there (decision D90).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- Longer than the arrow takes to get anywhere, in frames of a sixtieth of a second.
local SETTLED = 120
local FRAME = 1 / 60

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function push(goal: string, x: number?, z: number?)
	local at = if x and z then { x = x, z = z } else nil
	ShopSteps.pushRaw(harness, { tutorial = { step = 1, goal = goal, at = at } })
end

local function frames(count: number)
	for _ = 1, count do
		harness.frame:Fire(FRAME)
	end
end

-- The arrow in the world, or nil while there is none.
local function arrow(): Model?
	local found = harness.viewRoot:FindFirstChild("TutorialArrow", true)
	return if found and found:IsA("Model") then found else nil
end

-- Where the arrow points, on the ground, and how high its tip is.
local function tip(): Vector3
	return assert(arrow(), "expected the arrow"):GetPivot().Position
end

-- Checks that `beam` lies flat on the ground and runs from the player to under the arrow, short of
-- both.
local function expectOnTheWay(beam: Beam)
	local from = assert(beam.Attachment0, "expected where the trail starts")
	local to = assert(beam.Attachment1, "expected where the trail ends")
	local here = assert(harness.ownPosition, "expected a player") * Vector3.new(1, 0, 1)
	local way = tip() * Vector3.new(1, 0, 1) - here
	expect(beam.FaceCamera).toBe(false)
	for _, attachment in { from, to } do
		-- It goes along the X axis and is as wide as the Y axis says, so both are level.
		expect(attachment.WorldAxis:Dot(way.Unit)).toBeCloseTo(1, 3)
		expect(attachment.WorldSecondaryAxis.Y).toBeCloseTo(0, 3)
		local offset = attachment.WorldPosition * Vector3.new(1, 0, 1) - here
		expect(offset:Cross(way.Unit).Magnitude).toBeCloseTo(0, 2)
		expect(attachment.WorldPosition.Y).toBeLessThan(1)
	end
	local start = (from.WorldPosition * Vector3.new(1, 0, 1) - here).Magnitude
	local stop = (to.WorldPosition * Vector3.new(1, 0, 1) - here).Magnitude
	expect(start).toBeLessThan(8)
	expect(stop).toBeGreaterThan(start)
	expect(stop).toBeLessThan(way.Magnitude)
	expect(way.Magnitude - stop).toBeLessThan(8)
end

-- Whether the trail is drawn, once every beam of it is checked.
local function trail(): boolean
	local drawn = 0
	for _, beam in harness.viewRoot:GetDescendants() do
		if beam:IsA("Beam") and beam.Enabled then
			drawn += 1
			expectOnTheWay(beam)
		end
	end
	return drawn > 0
end

describe("TutorialView", function()
	it("tells the step in course and that it changed", function()
		local heard: { unknown } = {}
		ctx.TutorialView.Changed:Connect(function(view)
			table.insert(heard, if view then view.goal else "none")
		end)

		push("capture", 3010, 3020)
		local view = { step = 1, goal = "capture", at = { x = 3010, z = 3020 } }
		expect(ctx.TutorialView.view()).toEqual(view)
		ShopSteps.pushRaw(harness, {}, { "tutorial" })

		expect(ctx.TutorialView.view()).toBeNil()
		expect(heard).toEqual({ "capture", "none" })
	end)

	it("puts the arrow over the target", function()
		push("capture", 3040, 3020)
		frames(SETTLED)

		expect(tip().X).toBeCloseTo(3040, 1)
		expect(tip().Z).toBeCloseTo(3020, 1)
		-- Clear of the beast under it.
		expect(tip().Y).toBeGreaterThan(6)
		expect(trail()).toBe(true)
		for _, part in harness.viewRoot:GetDescendants() do
			if part:IsA("BasePart") then
				local loose = part.CanCollide or part.CanTouch or part.CanQuery
				expect(part.Anchored and not loose).toBe(true)
			end
		end
	end)
end)

describe("TutorialView targets", function()
	it("moves it when the target changes", function()
		push("capture", 3040, 3020)
		frames(SETTLED)
		local before = arrow()

		push("deliver", 3000, 2900)
		frames(3)

		-- It goes there: the same arrow, on its way, and not gone from one place to the other.
		expect(arrow()).toBe(before)
		expect(tip().Z).toBeLessThan(3019)
		expect(tip().Z).toBeGreaterThan(2901)
		frames(SETTLED)
		expect(tip().X).toBeCloseTo(3000, 1)
		expect(tip().Z).toBeCloseTo(2900, 1)
	end)

	it("takes it away without a target", function()
		push("capture", 3040, 3020)
		frames(2)

		push("upgrade")
		frames(1)
		expect(arrow()).toBeNil()
		expect(trail()).toBe(false)

		push("rare")
		frames(1)
		expect(arrow()).toBeNil()

		push("rare", 3040, 3020)
		frames(1)
		expect(arrow()).never.toBeNil()
		ShopSteps.pushRaw(harness, {}, { "tutorial" })
		frames(1)
		expect(arrow()).toBeNil()
	end)
end)

describe("TutorialView states", function()
	it("ignores a broken tutorial state", function()
		push("capture", 3040, 3020)
		local warn = jest.spyOn(require(ReplicatedStorage.Shared.Infra.Log), "warn")
		warn.mockImplementation(function() end)
		local broken: { unknown } = {
			"capture",
			{ goal = "capture" },
			{ step = 0, goal = "capture" },
			{ step = 7, goal = "capture" },
			{ step = 1.5, goal = "capture" },
			{ step = 1, goal = "dance" },
			{ step = 1, goal = "capture", at = 4 },
			{ step = 1, goal = "capture", at = { x = 1 } },
			{ step = 1, goal = "capture", at = { x = 0 / 0, z = 1 } },
			{ step = 1, goal = "capture", at = { x = math.huge, z = 1 } },
		}
		for _, value in broken do
			ShopSteps.pushRaw(harness, { tutorial = value })
		end
		frames(SETTLED)

		expect(warn).toHaveBeenCalledTimes(#broken)
		expect(tip().X).toBeCloseTo(3040, 1)
	end)
end)

describe("TutorialView ways", function()
	it("leads a player without Calm to their delivery zone before another Rare", function()
		local home = WorldLayout.plot(1).delivery.center
		ShopSteps.pushRaw(harness, { plot = 1, calmCharges = 1 })
		push("rare", 3040, 3020)
		frames(SETTLED)
		expect(ctx.TutorialView.isRefilling()).toBe(false)
		expect(tip().X).toBeCloseTo(3040, 1)

		ShopSteps.pushRaw(harness, { calmCharges = 0 })
		frames(SETTLED)

		expect(ctx.TutorialView.isRefilling()).toBe(true)
		expect(tip().X).toBeCloseTo(home.x, 1)
		expect(tip().Z).toBeCloseTo(home.z, 1)
		push("bring", 3040, 3020)
		expect(ctx.TutorialView.isRefilling()).toBe(false)
	end)

	it("draws no trail to a target the player already reached, nor without a character", function()
		push("capture", harness.here.X + 2, harness.here.Z)
		frames(2)
		expect(arrow()).never.toBeNil()
		expect(trail()).toBe(false)

		push("capture", harness.here.X + 60, harness.here.Z)
		frames(2)
		expect(trail()).toBe(true)
		harness.ownPosition = nil
		frames(1)
		expect(trail()).toBe(false)
		expect(arrow()).never.toBeNil()
	end)
end)

-- The near edge of Meadow: the biomes lie towards the smaller z.
local MEADOW = -WorldLayout.biome("Meadow").start

-- A beast at `z`, `x` studs from the middle of the biomes.
local function beastAt(x: number, z: number, state: string): Model
	return ClientHarness.beast(harness, state, Vector3.new(x, 2, z) - harness.here)
end

-- Puts the player at `z` with only Meadow open.
local function standAt(z: number)
	harness.ownPosition = Vector3.new(0, 3, z)
	ShopSteps.pushRaw(harness, { biomes = { "Meadow" } })
end

describe("TutorialView.leadToBeast", function()
	it("points at the nearest beast that sleeps, and at the next one once it is gone", function()
		standAt(MEADOW + 40)
		beastAt(5, MEADOW - 10, "Carried")
		local near = beastAt(10, MEADOW - 20, "Sleeping")
		beastAt(-10, MEADOW - 60, "Sleeping")
		task.wait()

		ctx.TutorialView.leadToBeast()
		frames(SETTLED)
		expect(tip().X).toBeCloseTo(10, 1)
		expect(tip().Z).toBeCloseTo(MEADOW - 20, 1)
		expect(ctx.TutorialView.view()).toBeNil()

		near:SetAttribute("State", "Carried")
		frames(SETTLED)
		expect(tip().X).toBeCloseTo(-10, 1)
	end)

	it("does not lead behind a gate the player has not opened", function()
		local gate = -WorldLayout.biome("Swamp").start
		standAt(gate + 5)
		beastAt(0, gate - 5, "Sleeping")
		beastAt(10, gate + 60, "Sleeping")
		task.wait()

		ctx.TutorialView.leadToBeast()
		frames(SETTLED)
		expect(tip().Z).toBeCloseTo(gate + 60, 1)
	end)
end)

describe("TutorialView.leadToBeast without a way", function()
	it("leads to the first biome while no beast is in sight, and stops after a while", function()
		standAt(MEADOW + 40)
		ctx.TutorialView.leadToBeast()
		frames(SETTLED)
		expect(tip().Z).toBeCloseTo(MEADOW, 1)
		expect(WorldLayout.biomeAt(tip().Z - 1)).toBe("Meadow")
		expect(trail()).toBe(true)

		frames(30 * 60)
		expect(arrow()).toBeNil()
	end)

	it("stops once the player holds a beast, and leaves the tutorial alone", function()
		standAt(MEADOW + 40)
		ctx.TutorialView.leadToBeast()
		frames(2)
		expect(arrow()).never.toBeNil()
		ShopSteps.carry(harness, 1)
		frames(1)
		expect(arrow()).toBeNil()

		push("collect", 3040, 3020)
		ctx.TutorialView.leadToBeast()
		frames(SETTLED)
		expect(tip().X).toBeCloseTo(3040, 1)
	end)
end)

describe("TutorialView of a busy player", function()
	it("shows no arrow on the treadmill, and shows it again off it", function()
		push("train", 3040, 3020)
		frames(2)
		expect(arrow()).never.toBeNil()

		local training = { speed = 0, at = harness.clock:now(), rate = 5, boostedUntil = 0 }
		ShopSteps.pushRaw(harness, { training = training })
		frames(2)
		expect(arrow()).toBeNil()

		ShopSteps.pushRaw(harness, {}, { "training" })
		frames(2)
		expect(arrow()).never.toBeNil()
	end)

	it("hangs lower for who carries a beast, clear of the Sleep bars", function()
		push("deliver", 3040, 3020)
		frames(SETTLED)
		local high = tip().Y

		ShopSteps.carry(harness, 1)
		frames(SETTLED)

		expect(tip().Y).toBeLessThan(high - 1)
	end)
end)
