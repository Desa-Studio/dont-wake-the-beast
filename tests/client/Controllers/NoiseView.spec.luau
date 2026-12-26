--!strict
-- Tests for NoiseView: who runs near a beast that sleeps sees on the ground how far they are heard, and whether
-- somebody does.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Noise = require(ReplicatedStorage.Shared.Config.Noise)
local Trip = require(ReplicatedStorage.Shared.Config.Trip)
local NoiseRules = require(ReplicatedStorage.Shared.Rules.NoiseRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local FRAME = 1 / 60
local HEARD, FAR = Trip.NoticeDistance - 2, Trip.NoticeDistance + 4

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	task.wait()
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function play(seconds: number)
	for _ = 1, math.round(seconds / FRAME) do
		harness.frame:Fire(FRAME)
	end
end

-- The pieces of the wave that show now.
local function shown(name: string?): { CylinderHandleAdornment }
	local found = {}
	for _, item in harness.viewRoot:GetDescendants() do
		if
			item:IsA("CylinderHandleAdornment")
			and item.Visible
			and item.Name == (name or "Noise")
		then
			table.insert(found, item)
		end
	end
	return found
end

-- A beast sleeps `studs` from the player, who runs until the wave has all its size.
local function runBy(studs: number): Model
	local model = ClientHarness.beast(harness, "Sleeping", Vector3.new(studs, 0, 0))
	ClientHarness.check(harness)
	ctx.Input.ActionBegan:Fire("Sprint")
	play(Noise.CheckSeconds + Noise.GrowSeconds + 0.1)
	return model
end

-- How much of a circle `pieces` cover.
local function covered(pieces: { CylinderHandleAdornment }): number
	local degrees = 0
	for _, piece in pieces do
		degrees += piece.Angle
	end
	return degrees / 360
end

describe("The noise of who runs near a sleeping beast", function()
	it("reaches as far as the rule says, around them, on the ground", function()
		runBy(HEARD)
		local pieces = shown()
		expect(#pieces > 0).toBe(true)
		for _, piece in pieces do
			expect(piece.Radius).toBeCloseTo(Trip.NoticeDistance, 3)
			local spot = piece.Adornee :: BasePart
			expect(spot.Position).toEqual(Vector3.new(harness.here.X, Noise.Lift, harness.here.Z))
			expect(spot.CanCollide or spot.CanQuery or spot.CanTouch).toBe(false)
		end
	end)

	it("is a whole line when nobody hears and a broken one when somebody does", function()
		local model = runBy(FAR)
		expect(#shown()).toBe(1)
		expect(covered(shown())).toBeCloseTo(1, 3)
		expect(shown()[1].Color3).toEqual(Noise.Quiet.Color)
		model:Destroy()
		task.wait()
		runBy(HEARD)
		expect(#shown()).toBe(Noise.Heard.Pieces)
		expect(covered(shown())).toBeCloseTo(Noise.Heard.Share, 3)
		expect(shown()[1].Color3).toEqual(Noise.Heard.Color)
	end)

	it("goes with them", function()
		runBy(HEARD)
		harness.ownPosition = harness.here + Vector3.new(3, 4, -2)
		harness.frame:Fire(FRAME)
		local spot = shown()[1].Adornee :: BasePart
		-- A jump does not lift it.
		expect(spot.Position).toEqual(
			Vector3.new(harness.here.X + 3, Noise.Lift, harness.here.Z - 2)
		)
	end)

	it("comes again and again while they run, and is gone a moment after they stop", function()
		runBy(HEARD)
		play(Noise.EverySeconds)
		expect(#shown() > 0).toBe(true)
		ctx.Input.ActionEnded:Fire("Sprint")
		play(Noise.EverySeconds)
		expect(#shown()).toBe(0)
		play(2 * Noise.EverySeconds)
		expect(#shown()).toBe(0)
	end)
end)

describe("The border of the noise", function()
	it("is dark, at both sides of the line nobody hears, and goes when it does", function()
		runBy(FAR)
		local line, edges = shown()[1], shown("NoiseEdge")
		local camera = Workspace.CurrentCamera
		local edge = NoiseRules.edgeOn(if camera then camera.ViewportSize.Y else 0)
		table.sort(edges, function(a: CylinderHandleAdornment, b: CylinderHandleAdornment)
			return a.Radius < b.Radius
		end)
		expect(#edges).toBe(2)
		expect(edges[1].Radius).toBeCloseTo(line.InnerRadius, 3)
		expect(edges[1].InnerRadius).toBeCloseTo(line.InnerRadius - edge, 3)
		expect(edges[2].InnerRadius).toBeCloseTo(line.Radius, 3)
		expect(edges[2].Radius).toBeCloseTo(line.Radius + edge, 3)
		expect(edges[1].Color3).toEqual(Noise.EdgeColor)
		ctx.Input.ActionEnded:Fire("Sprint")
		play(2 * Noise.EverySeconds)
		expect(#shown("NoiseEdge")).toBe(0)
	end)

	it("is not there for the line somebody hears, which is seen on any ground", function()
		runBy(HEARD)
		expect(#shown("NoiseEdge")).toBe(0)
	end)
end)

describe("The noise seen from afar", function()
	it("is of who hears, however far behind the camera is", function()
		local model = ClientHarness.beast(harness, "Sleeping", Vector3.new(HEARD, 0, 0))
		ClientHarness.check(harness)
		harness.here += Vector3.new(0, 60, 100)
		ctx.Input.ActionBegan:Fire("Sprint")
		play(Noise.CheckSeconds + Noise.GrowSeconds + 0.1)
		expect(#shown()).toBe(Noise.Heard.Pieces)
		play(0.3)
		local body = assert(model.PrimaryPart, "it has no body")
		expect(ctx.BeastView.hasHeard(body)).toBe(true)
	end)
end)

describe("The noise of who dies as they run", function()
	it("ends, and comes back with them", function()
		runBy(HEARD)
		local at = harness.ownPosition
		harness.ownPosition = nil
		play(2 * Noise.EverySeconds)
		expect(#shown()).toBe(0)
		harness.ownPosition = at
		ctx.Input.ActionBegan:Fire("Sprint")
		play(Noise.CheckSeconds + Noise.GrowSeconds + 0.1)
		expect(#shown()).toBe(Noise.Heard.Pieces)
	end)
end)

describe("No noise to show", function()
	it("for who walks", function()
		ClientHarness.beast(harness, "Sleeping", Vector3.new(HEARD, 0, 0))
		ClientHarness.check(harness)
		play(1)
		expect(#shown()).toBe(0)
	end)

	it("with nobody asleep around", function()
		runBy(Trip.NoticeDistance * Noise.NearFactor + 1)
		expect(#shown()).toBe(0)
	end)

	it("for who has no room for another beast: they run home, and other things matter", function()
		jest.spyOn(ctx.Carry, "freeSlots").mockReturnValue(0)
		runBy(HEARD)
		expect(#shown()).toBe(0)
	end)
end)

describe("The noise for who asked for less motion", function()
	it("does not move: it is there, with all its size, while they run", function()
		local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
		jest.spyOn(CameraShot, "isStill").mockReturnValue(true)
		ClientHarness.beast(harness, "Sleeping", Vector3.new(HEARD, 0, 0))
		ClientHarness.check(harness)
		ctx.Input.ActionBegan:Fire("Sprint")
		play(Noise.CheckSeconds + 2 * FRAME)
		for _ = 1, 20 do
			play(0.1)
			expect(#shown()).toBe(Noise.Heard.Pieces)
			expect(shown()[1].Radius).toBeCloseTo(Trip.NoticeDistance, 3)
			expect(shown()[1].Transparency).toBeCloseTo(Noise.Heard.Through, 3)
		end
		ctx.Input.ActionEnded:Fire("Sprint")
		play(Noise.CheckSeconds + 2 * FRAME)
		expect(#shown()).toBe(0)
	end)
end)
