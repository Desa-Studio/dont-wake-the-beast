--!strict
-- Tests for TutorialView: the step of the tutorial in course, the arrow over where it takes the
-- player and the trail that leads there (decision D90).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local StandRules = require(ReplicatedStorage.Shared.Rules.StandRules)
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

-- Where every arrow on the ground is, from the player on: they lie flat, and look along the way.
local function arrows(): { Vector3 }
	local found: { CFrame } = {}
	for _, model in harness.viewRoot:GetDescendants() do
		if model:IsA("Model") and model.Name == "Arrow" then
			local bars = model:GetChildren()
			-- The middle of what it covers: its two arms are not cut alike where they meet.
			local middle, ground = Vector3.zero, 0
			for _, bar in bars do
				-- Reason: the arrows are made of parts alone.
				local part = bar :: Part
				expect(part.CFrame.UpVector.Y).toBeCloseTo(1, 3)
				local covers = part.Size.X * part.Size.Z
				middle += part.Position * covers
				ground += covers
			end
			table.insert(found, CFrame.new(middle / ground))
		end
	end
	local here = (harness.ownPosition or Vector3.zero) * Vector3.new(1, 0, 1)
	local places: { Vector3 } = {}
	for _, frame in found do
		table.insert(places, frame.Position)
	end
	table.sort(places, function(a: Vector3, b: Vector3): boolean
		return (a - here).Magnitude < (b - here).Magnitude
	end)
	return places
end

-- Whether the arrows are drawn, once it is checked that they start by the player.
local function trail(): boolean
	local places = arrows()
	if #places == 0 then
		return false
	end
	local here = assert(harness.ownPosition, "expected a player") * Vector3.new(1, 0, 1)
	expect((places[1] - here).Magnitude).toBeLessThan(8)
	return true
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
		-- One after the other, straight to under the arrow and short of it.
		local places = arrows()
		for _, place in places do
			expect(place.Z - harness.here.Z).toBeCloseTo((place.X - harness.here.X) / 2, 1)
			expect(place.Y).toBeLessThan(1)
		end
		local last = (places[#places] - tip()) * Vector3.new(1, 0, 1)
		expect(last.Magnitude).toBeGreaterThan(3)
		expect(last.Magnitude).toBeLessThan(12)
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

describe("TutorialView round what is solid", function()
	-- How near the arrows go to `middle`.
	local function nearest(middle: Vector3): number
		local least = math.huge
		for _, place in arrows() do
			least = math.min(least, ((place - middle) * Vector3.new(1, 0, 1)).Magnitude)
		end
		return least
	end

	it("goes round a beast that sleeps in between, and straight once it is gone", function()
		local middle = harness.here + Vector3.new(30, 0, 0)
		local beast = ClientHarness.beast(harness, "Sleeping", Vector3.new(30, 0, 0))
		task.wait()
		push("capture", harness.here.X + 60, harness.here.Z)
		frames(SETTLED)
		expect(nearest(middle)).toBeGreaterThan(2)

		beast:SetAttribute("State", "Gone")
		push("capture", harness.here.X + 60.5, harness.here.Z)
		frames(SETTLED)
		expect(nearest(middle)).toBeLessThan(2.4)
	end)

	it(
		"leads out of a plot round its treadmill, and keeps the way as the player follows it",
		function()
			local plot = WorldLayout.plot(3)
			harness.ownPosition = Vector3.new(plot.delivery.center.x, 3, plot.delivery.center.z)
			push("capture", plot.origin.x, -150)
			frames(SETTLED)
			for _, place in arrows() do
				local at = { x = place.X, z = place.Z }
				expect(WorldLayout.inRectangle(at, plot.treadmill, plot.treadmillSize)).toBe(false)
			end
			local side = arrows()[4].X - plot.origin.x

			harness.ownPosition = arrows()[2] + Vector3.new(0, 3, 0)
			frames(SETTLED)
			expect((arrows()[2].X - plot.origin.x) * side).toBeGreaterThan(0)
			expect(trail()).toBe(true)
		end
	)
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

describe("TutorialView.leadTo", function()
	it("leads to the treadmill and to the circle of a stand of the own plot", function()
		standAt(MEADOW + 40)
		ShopSteps.pushRaw(harness, { plot = 3 })
		ctx.TutorialView.leadTo("Treadmill")
		frames(SETTLED)
		local treadmill = WorldLayout.plot(3).treadmill
		expect(tip().X).toBeCloseTo(treadmill.x, 1)
		expect(tip().Z).toBeCloseTo(treadmill.z, 1)

		for _, panel in { "Upgrades", "Rebirth", "Biomes" } :: { any } do
			ctx.TutorialView.leadTo(panel)
			frames(SETTLED)
			local spot = assert(StandRules.spot(3, panel), "expected a stand")
			expect(tip().X).toBeCloseTo(spot.center.x, 1)
			expect(tip().Z).toBeCloseTo(spot.center.z, 1)
		end
	end)

	it("goes away once the player opens the window or gets on the treadmill", function()
		standAt(MEADOW + 40)
		ShopSteps.pushRaw(harness, { plot = 3 })
		ctx.TutorialView.leadTo("Rebirth")
		frames(2)
		expect(arrow()).never.toBeNil()
		ctx.PanelControls.open("Rebirth")
		frames(2)
		ctx.PanelControls.close()
		frames(2)
		expect(arrow()).toBeNil()

		ctx.TutorialView.leadTo("Treadmill")
		frames(2)
		expect(arrow()).never.toBeNil()
		local training = { speed = 0, at = harness.clock:now(), rate = 5, boostedUntil = 0 }
		ShopSteps.pushRaw(harness, { training = training })
		frames(2)
		expect(arrow()).toBeNil()
	end)

	it("passes by the beasts that will not do", function()
		standAt(MEADOW + 40)
		beastAt(5, MEADOW - 10, "Sleeping")
		local epic = beastAt(-10, MEADOW - 60, "Sleeping")
		epic:SetAttribute("Species", "meadow_epic")
		task.wait()

		ctx.TutorialView.leadTo("Beast", { isEpic = true })
		frames(SETTLED)
		expect(tip().X).toBeCloseTo(-10, 1)
	end)

	it(
		"leads to the start of the biome that is wanted while none of its beasts is in sight",
		function()
			standAt(MEADOW + 40)
			beastAt(5, MEADOW - 10, "Sleeping")
			task.wait()
			ctx.TutorialView.leadTo("Beast", { biome = "Swamp" })
			frames(SETTLED)
			expect(tip().Z).toBeCloseTo(-WorldLayout.biome("Swamp").start, 1)
		end
	)

	it("does nothing without a plot, nor in the tutorial", function()
		standAt(MEADOW + 40)
		ctx.TutorialView.leadTo("Upgrades")
		frames(2)
		expect(arrow()).toBeNil()

		push("collect", 3040, 3020)
		ctx.TutorialView.leadTo("Beast")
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
