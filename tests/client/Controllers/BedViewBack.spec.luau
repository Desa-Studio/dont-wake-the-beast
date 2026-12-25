--!strict
-- Tests for BedView when the player comes back and their beast woke up meanwhile: it waits in the bed to be seen
-- and is never in the pen too (spec 010, P).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Bed = require(ReplicatedStorage.Shared.Config.Bed)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local BedRules = require(ReplicatedStorage.Shared.Rules.BedRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local BedScene = require(ReplicatedStorage.Tests.client.BedScene)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local PenHarness = require(ReplicatedStorage.Tests.client.PenHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local OWN, OTHER = PenHarness.Own, PenHarness.Other
-- The beast that woke up, and the pen it is in.
local WOKE = { species = "meadow_common", size = "Large", number = 1 }
local PEN: { PenHarness.Beast } =
	{ { species = "meadow_rare" }, { species = "meadow_common", size = "Large" } }

local harness: ClientHarness.Harness
local context: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	context = ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- How many beasts of the pen of plot 1 and of its bed are drawn.
local function drawn(): { number }
	local bed = if BedScene.drawingOf(harness, 1) then 1 else 0
	return { #PenHarness.drawingsOf(harness, 1), bed }
end

local function checks(count: number)
	for _ = 1, count do
		ClientHarness.check(harness)
	end
end

-- Has nobody look at the bed.
local function lookAway()
	harness.toScreen = function(): Vector2?
		return nil
	end
end

describe("BedView waiting", function()
	it("has the one that woke up while the player was away wait until they look", function()
		local isLooking = false
		harness.toScreen = function(): Vector2?
			return if isLooking then Vector2.zero else nil
		end
		local model = BedScene.plot(harness, 1, OWN)
		BedScene.push(harness, { woke = WOKE, pen = PEN })
		PenHarness.show(model, 1, PEN)
		ClientHarness.check(harness)
		ClientHarness.check(harness)
		expect(BedScene.signOf(harness, 1)).toBe(Copy.Dreams.Up)
		expect(#PenHarness.drawingsOf(harness, 1)).toBe(1)

		-- From the gate it does not count: the treadmill may stand before the bed.
		isLooking = true
		harness.here = BedRules.place(1).Position + Vector3.new(0, 8, -55)
		ClientHarness.check(harness)
		expect(BedScene.signOf(harness, 1)).toBe(Copy.Dreams.Up)
		PenHarness.cameraNear(harness, 1, 20)
		ClientHarness.check(harness)
		expect(BedScene.signOf(harness, 1)).toBe(Copy.Dreams.GrewBig)
		BedScene.frames(harness, Bed.Morning.Seconds + 0.5)
		expect(BedScene.drawingOf(harness, 1)).toBeNil()
		expect(#PenHarness.drawingsOf(harness, 1)).toBe(2)

		-- Told once.
		ClientHarness.check(harness)
		expect(BedScene.signOf(harness, 1)).toBe(Copy.Dreams.Empty)
	end)
end)

describe("The sign over who woke up", function()
	it("hangs low from far too, where the line of goals does not cover it", function()
		lookAway()
		BedScene.plot(harness, 1, OWN)
		PenHarness.cameraNear(harness, 1, 60)
		checks(2)
		local anchor = BedScene.bedOf(harness, 1):FindFirstChild("BedSign", true) :: BasePart
		local ground = BedRules.place(1).Position.Y
		expect(anchor.Position.Y - ground).toBeGreaterThan(Bed.SignHigh + 1)

		BedScene.push(harness, { woke = WOKE, pen = PEN })
		checks(2)
		expect(BedScene.signOf(harness, 1)).toBe(Copy.Dreams.Up)
		expect(anchor.Position.Y - ground).toBeCloseTo(Bed.SignHigh, 1)
	end)
end)

describe("BedView waiting and the pen", function()
	it(
		"keeps it out of the pen while the player is far, and waits for them to come back",
		function()
			lookAway()
			local model = BedScene.plot(harness, 1, OWN)
			BedScene.push(harness, { woke = WOKE, pen = PEN })
			PenHarness.show(model, 1, PEN)
			checks(2)
			expect(drawn()).toEqual({ 1, 1 })

			PenHarness.cameraNear(harness, 1, WorldConfig.PenViewDistance * 2)
			checks(2)
			expect(drawn()).toEqual({ 1, 0 })
			-- Longer than it waits for who is there.
			for _ = 1, 500 do
				harness.frame:Fire(BeastLook.ViewCheckSeconds)
			end

			PenHarness.cameraNear(harness, 1, 20)
			checks(2)
			expect(drawn()).toEqual({ 1, 1 })
			expect(BedScene.signOf(harness, 1)).toBe(Copy.Dreams.Up)
		end
	)

	it("keeps it out of the pen while the beds of others are drawn first", function()
		lookAway()
		for index = 2, WorldConfig.PlotCount do
			local model = BedScene.plot(harness, index, OTHER)
			model:SetAttribute("NapSpecies", "meadow_common")
			model:SetAttribute("NapUntil", harness.clock:now() + 1000)
		end
		local own = BedScene.plot(harness, 1, OWN)
		BedScene.push(harness, { woke = WOKE, pen = PEN })
		PenHarness.show(own, 1, PEN)
		local pens = {}
		for at = 1, WorldConfig.PlotCount do
			checks(1)
			pens[at] = drawn()[1]
		end
		expect(math.max(table.unpack(pens))).toBe(1)
		expect(drawn()).toEqual({ 1, 1 })
	end)
end)

describe("BedView waiting and who asks", function()
	it("takes it from a pen that was drawn before the server told", function()
		lookAway()
		local model = BedScene.plot(harness, 1, OWN)
		PenHarness.show(model, 1, PEN)
		checks(2)
		expect(drawn()).toEqual({ 2, 0 })
		BedScene.push(harness, { woke = WOKE, pen = PEN })
		checks(2)
		expect(drawn()).toEqual({ 1, 1 })
	end)

	it("tells the pen whichever of the two looks first", function()
		BedScene.plot(harness, 1, OWN)
		BedScene.push(harness, { woke = WOKE, pen = PEN })
		task.wait()
		expect(context.BedView.rising(1)).toBeDefined()
	end)
end)

describe("BedView waiting and a sale", function()
	it("does not show one that was sold before its bed was drawn", function()
		BedScene.plot(harness, 1, OWN)
		BedScene.push(harness, { woke = WOKE, pen = { PEN[1] } })
		checks(2)
		expect(drawn()).toEqual({ 0, 0 })
		expect(BedScene.signOf(harness, 1)).toBe(Copy.Dreams.Empty)
	end)

	it("lets go of one that is sold while it waits", function()
		lookAway()
		local model = BedScene.plot(harness, 1, OWN)
		BedScene.push(harness, { woke = WOKE, pen = PEN })
		PenHarness.show(model, 1, PEN)
		checks(2)
		expect(drawn()).toEqual({ 1, 1 })
		BedScene.push(harness, { pen = { PEN[1] } })
		PenHarness.show(model, 1, { PEN[1] })
		checks(2)
		expect(drawn()).toEqual({ 1, 0 })
		expect(BedScene.signOf(harness, 1)).toBe(Copy.Dreams.Empty)
	end)
end)
