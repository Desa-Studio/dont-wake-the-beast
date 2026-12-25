--!strict
-- Tests for BedView: the bed of each plot, who sleeps in it, its sign and its morning (spec 010, P).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Bed = require(ReplicatedStorage.Shared.Config.Bed)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local BedRules = require(ReplicatedStorage.Shared.Rules.BedRules)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local PenHarness = require(ReplicatedStorage.Tests.client.PenHarness)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local OWN, OTHER, FRAME = PenHarness.Own, PenHarness.Other, PenHarness.Frame

local harness: ClientHarness.Harness

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- Plot `index` of `owner` with nobody in the pen.
local function plot(index: number, owner: number): Model
	PenHarness.cameraNear(harness, index, 20)
	return PenHarness.plotWith(harness, index, PenHarness.coins(owner, 0), {})
end

-- Sends a small beast to the bed of `model` for `seconds`, as the server writes it.
local function nap(model: Model, seconds: number, size: string?, grown: string?)
	model:SetAttribute("NapSpecies", "meadow_common")
	model:SetAttribute("NapSize", size)
	model:SetAttribute("NapGrown", grown)
	model:SetAttribute("NapUntil", harness.clock:now() + seconds)
	ClientHarness.check(harness)
end

local function leave(model: Model)
	for _, name in { "NapSpecies", "NapSize", "NapGrown", "NapUntil" } do
		model:SetAttribute(name, nil)
	end
	ClientHarness.check(harness)
end

local function bedOf(index: number): Instance
	local views = assert(harness.viewRoot:FindFirstChild("BedViews"), "expected the beds")
	return assert(views:FindFirstChild(`Plot{index}`), "expected a bed")
end

local function drawingOf(index: number): Model?
	return bedOf(index):FindFirstChild("BedBeast", true) :: Model?
end

-- What the sign of the bed says, or nil when it does not show.
local function signOf(index: number): string?
	local gui = assert(bedOf(index):FindFirstChildWhichIsA("BillboardGui", true), "expected a sign")
	local label = assert(gui:FindFirstChildWhichIsA("TextLabel", true), "expected its text")
	return if gui.Enabled then label.Text else nil
end

-- Whether the moon of the bed gives light.
local function isLit(index: number): boolean
	local lamp = bedOf(index):FindFirstChildWhichIsA("PointLight", true)
	return assert(lamp, "expected a lamp").Enabled
end

local function has(index: number, name: string): boolean
	return bedOf(index):FindFirstChild(name, true) ~= nil
end

-- Lets `seconds` go by, frame after frame.
local function frames(seconds: number)
	for _ = 1, math.ceil(seconds / FRAME) do
		harness.frame:Fire(FRAME)
	end
end

describe("BedView empty", function()
	it("has a bed open on every plot, and only the player's own asks for a beast", function()
		plot(1, OWN)
		plot(2, OTHER)
		ClientHarness.check(harness)

		expect({ has(1, "Blanket"), has(2, "Blanket") }).toEqual({ true, true })
		expect(signOf(1)).toBe(Copy.Dreams.Empty)
		expect(signOf(2)).toBeNil()
		expect({ isLit(1), isLit(2) }).toEqual({ true, false })
		for _, part in bedOf(1):QueryDescendants("BasePart") do
			assert(part:IsA("BasePart"), "expected a part")
			-- Only the box of a tap is found by a ray.
			local isTouch = part.Name == "Touch"
			expect({ part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch }).toEqual({
				true,
				false,
				isTouch,
				false,
			})
		end
	end)
end)

describe("BedView switched off", function()
	it("says on the player's own bed that it is closed, until it opens again", function()
		plot(1, OWN)
		plot(2, OTHER)
		Steps.push(harness, { switchedOff = { Bed = true } })
		ClientHarness.check(harness)
		expect(signOf(1)).toBe(Copy.Dreams.Closed)
		expect(signOf(2)).toBeNil()

		Steps.push(harness, { switchedOff = {} })
		ClientHarness.check(harness)
		expect(signOf(1)).toBe(Copy.Dreams.Empty)
	end)

	it("goes on with who sleeps in it", function()
		nap(plot(1, OWN), 600, nil, "Large")
		Steps.push(harness, { switchedOff = { Bed = true } })
		ClientHarness.check(harness)
		expect(drawingOf(1)).toBeDefined()
		expect(signOf(1)).toBe("Wakes up BIG in 10m")
	end)
end)

describe("BedView tap", function()
	it("is for the player's own bed alone", function()
		plot(1, OWN)
		plot(2, OTHER)
		ClientHarness.check(harness)
		local function reach(index: number): number
			local tap = bedOf(index):FindFirstChildWhichIsA("ClickDetector", true)
			return assert(tap, "expected a detector").MaxActivationDistance
		end
		expect({ reach(1), reach(2) }).toEqual({ Bed.TapStuds, 0 })
	end)
end)

describe("BedView asleep", function()
	it("lays the beast under its blanket with its letters and says how long is left", function()
		local model = plot(1, OWN)
		nap(model, 27120, nil, "Large")

		expect(drawingOf(1)).toBeDefined()
		expect({ has(1, "Cover"), has(1, "Z"), has(1, "Blanket") }).toEqual({ true, true, false })
		expect(signOf(1)).toBe("Wakes up BIG in 7h 32m")

		ClientHarness.advance(harness, 60)
		ClientHarness.check(harness)
		expect(signOf(1)).toBe("Wakes up BIG in 7h 31m")
	end)

	it("lies on the mattress, inside the bed", function()
		nap(plot(3, OWN), 60, "Small", nil)
		local drawing = assert(drawingOf(3), "expected a beast")
		local at = BedRules.place(3):PointToObjectSpace(drawing:GetPivot().Position)
		expect(math.abs(at.X) < Bed.Size.X / 2).toBe(true)
		expect(math.abs(at.Z) < Bed.Size.Z / 2).toBe(true)
		expect(at.Y > Bed.Top - 1 and at.Y < Bed.Top + Bed.Most.Y).toBe(true)
		expect(signOf(3)).toBe("Wakes up bigger in 1m")
	end)

	it("draws those of others only near the camera", function()
		local model = plot(2, OTHER)
		PenHarness.cameraNear(harness, 2, 200)
		nap(model, 600, nil, "Large")
		expect(drawingOf(2)).toBeNil()

		PenHarness.cameraNear(harness, 2, 20)
		ClientHarness.check(harness)
		expect(drawingOf(2)).toBeDefined()
	end)
end)

describe("BedView sign", function()
	it(
		"hangs over the bed from afar and under it from near, where the HUD leaves it clear",
		function()
			plot(1, OWN)
			ClientHarness.check(harness)
			local anchor =
				assert(bedOf(1):FindFirstChild("BedSign", true), "expected a sign") :: BasePart
			local bed = BedRules.place(1).Position
			harness.here = bed + Vector3.new(0, 8, -60)
			ClientHarness.check(harness)
			expect(anchor.Position.Y > bed.Y + Bed.Top + Bed.Most.Y).toBe(true)
			harness.here = bed + Vector3.new(0, 8, -30)
			ClientHarness.check(harness)
			expect(anchor.Position.Y < bed.Y + Bed.Top).toBe(true)
		end
	)
end)

describe("BedView morning", function()
	it("has one whose time came while its owner was away sit up and wait", function()
		nap(plot(1, OWN), -100, nil, "Large")
		expect(drawingOf(1)).toBeDefined()
		expect({ has(1, "Cover"), has(1, "Z") }).toEqual({ false, false })
		expect(signOf(1)).toBe(Copy.Dreams.Up)
	end)

	it("grows it, and only then the pen has it", function()
		local model = plot(1, OWN)
		nap(model, 10, nil, "Large")
		local drawing = assert(drawingOf(1), "expected a beast")
		local before = drawing:GetScale()

		ClientHarness.advance(harness, 10)
		PenHarness.show(model, 1, { { species = "meadow_common", size = "Large" } })
		leave(model)
		expect(signOf(1)).toBe(Copy.Dreams.GrewBig)
		frames(Bed.Morning.GrowFrom + Bed.Morning.GrowSeconds)
		expect(drawing:GetScale() / before).toBeCloseTo(1.25, 1)
		expect(#PenHarness.drawingsOf(harness, 1)).toBe(0)

		-- One of the two is always there.
		local spot = BedRules.spot(1)
		for _ = 1, 200 do
			frames(FRAME)
			local drawn = PenHarness.drawingsOf(harness, 1)
			expect(#drawn + if drawingOf(1) then 1 else 0).toBe(1)
			if #drawn == 1 then
				break
			end
		end
		expect(has(1, "Blanket")).toBe(true)
		local at = PenHarness.drawingsOf(harness, 1)[1]:GetPivot().Position
		expect((Vector2.new(at.X, at.Z) - Vector2.new(spot.x, spot.z)).Magnitude < 2).toBe(true)
	end)
end)

describe("BedView morning and the pen", function()
	it("has only the one that slept come from the bed", function()
		local model = plot(1, OWN)
		nap(model, 10, nil, "Large")
		ClientHarness.advance(harness, 10)
		PenHarness.show(model, 1, {
			{ species = "meadow_rare" },
			{ species = "meadow_common", size = "Large" },
		})
		leave(model)
		frames(Bed.Morning.Seconds + 0.5)
		local spot, near = BedRules.spot(1), 0
		for _, drawing in PenHarness.drawingsOf(harness, 1) do
			local at = drawing:GetPivot().Position
			near += if math.abs(at.Z - spot.z) < 2 then 1 else 0
		end
		expect(near).toBe(1)
	end)
end)

describe("BedView morning with less to show", function()
	it("also has it with few effects, without its light", function()
		local listener = assert(harness.stateListener, "expected ClientState to be listening")
		listener({
			values = { settings = { sound = true, music = true, effects = "Low" } },
			cleared = {},
		})
		local model = plot(1, OWN)
		nap(model, 10, nil, "Large")
		expect(isLit(1)).toBe(false)
		ClientHarness.advance(harness, 10)
		leave(model)
		expect(signOf(1)).toBe(Copy.Dreams.GrewBig)
	end)

	it("has none for who asked for less motion: the pen has it at once", function()
		local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
		jest.spyOn(CameraShot, "isStill").mockReturnValue(true)
		local model = plot(1, OWN)
		nap(model, 10, nil, "Large")
		ClientHarness.advance(harness, 10)
		PenHarness.show(model, 1, { { species = "meadow_common", size = "Large" } })
		leave(model)
		ClientHarness.check(harness)
		expect(drawingOf(1)).toBeNil()
		expect(#PenHarness.drawingsOf(harness, 1)).toBe(1)
	end)

	it("has no morning for one that left before its time, nor when its owner goes", function()
		local model = plot(1, OWN)
		nap(model, 100, nil, "Large")
		leave(model)
		expect(drawingOf(1)).toBeNil()

		nap(model, 10, nil, "Large")
		ClientHarness.advance(harness, 10)
		model:SetAttribute("OwnerUserId", nil)
		leave(model)
		expect(drawingOf(1)).toBeNil()
	end)
end)

describe("BedView when the player comes back", function()
	it("has the one that woke up while the player was away wait until they look", function()
		local isLooking = false
		harness.toScreen = function(): Vector2?
			return if isLooking then Vector2.zero else nil
		end
		local model = plot(1, OWN)
		local listener = assert(harness.stateListener, "expected ClientState to be listening")
		listener({
			values = { woke = { species = "meadow_common", size = "Large", number = 1 } },
			cleared = {},
		})
		PenHarness.show(model, 1, {
			{ species = "meadow_rare" },
			{ species = "meadow_common", size = "Large" },
		})
		ClientHarness.check(harness)
		ClientHarness.check(harness)
		expect(signOf(1)).toBe(Copy.Dreams.Up)
		expect(#PenHarness.drawingsOf(harness, 1)).toBe(1)

		-- From the gate it does not count: the treadmill may stand before the bed.
		isLooking = true
		harness.here = BedRules.place(1).Position + Vector3.new(0, 8, -55)
		ClientHarness.check(harness)
		expect(signOf(1)).toBe(Copy.Dreams.Up)
		PenHarness.cameraNear(harness, 1, 20)
		ClientHarness.check(harness)
		expect(signOf(1)).toBe(Copy.Dreams.GrewBig)
		frames(Bed.Morning.Seconds + 0.5)
		expect(drawingOf(1)).toBeNil()
		expect(#PenHarness.drawingsOf(harness, 1)).toBe(2)

		-- Told once.
		ClientHarness.check(harness)
		expect(signOf(1)).toBe(Copy.Dreams.Empty)
	end)
end)
