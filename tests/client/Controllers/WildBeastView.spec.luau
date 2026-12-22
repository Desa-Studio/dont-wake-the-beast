--!strict
-- Tests for WildBeastView: each client draws the wild beasts of Canyon pacing where the server's
-- clock says, facing the way they go and moving their legs (decision D80).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local WildLook = require(ReplicatedStorage.Shared.Config.WildLook)
local PatrolRules = require(ReplicatedStorage.Shared.Rules.PatrolRules)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local LENGTH = 80
local SECONDS = 10

local harness: ClientHarness.Harness

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- A wild beast's model as Services/WildBeasts builds it, its patrol around where the player is.
local function wild(name: string, phase: number): Model
	local model = Instance.new("Model")
	model.Name = name
	model:SetAttribute("Species", "canyon_rare")
	model:SetAttribute("CenterX", harness.here.X)
	model:SetAttribute("CenterZ", harness.here.Z)
	model:SetAttribute("Length", LENGTH)
	model:SetAttribute("Seconds", SECONDS)
	model:SetAttribute("Phase", phase)
	CollectionService:AddTag(model, "WildBeast")
	model.Parent = harness.serverRoot
	task.wait()
	return model
end

local function drawingOf(name: string): Model?
	local views = harness.viewRoot:FindFirstChild("WildBeastViews")
	local found = views and views:FindFirstChild(name)
	return if found and found:IsA("Model") then found else nil
end

local function torsoOf(name: string): BasePart
	local drawing = assert(drawingOf(name), `expected a drawing of {name}`)
	return assert(drawing.PrimaryPart, "expected the body of the drawing")
end

-- The x the patrol of `phase` has now.
local function expectedX(phase: number): number
	local center = { x = harness.here.X, z = harness.here.Z }
	return PatrolRules.positionAt(center, LENGTH, SECONDS, phase, harness.clock:now()).x
end

-- Moves the time on by `seconds` in frames of a sixtieth of a second.
local function play(seconds: number)
	for _ = 1, math.round(seconds * 60) do
		ClientHarness.advance(harness, 1 / 60)
	end
end

describe("WildBeastView", function()
	it("places each wild beast where its patrol is now", function()
		wild("Wild1", 0)
		wild("Wild2", 0.4)

		for _ = 1, 3 do
			ClientHarness.advance(harness, 1.7)
			expect(torsoOf("Wild1").Position.X).toBeCloseTo(expectedX(0), 2)
			expect(torsoOf("Wild2").Position.X).toBeCloseTo(expectedX(0.4), 2)
			expect(torsoOf("Wild1").Position.Z).toBeCloseTo(harness.here.Z, 2)
		end
	end)

	it("faces the way it goes, and turns round at the end of its patrol", function()
		wild("Wild1", 0)
		play(2)
		expect(torsoOf("Wild1").CFrame.LookVector.X > 0.9).toBe(true)

		play(5)

		expect(torsoOf("Wild1").CFrame.LookVector.X < -0.9).toBe(true)
	end)
end)

describe("WildBeastView drawings", function()
	it("moves its legs, two against two, and stands on them", function()
		wild("Wild1", 0)
		play(1)
		local torso = torsoOf("Wild1")
		local bottom = torso.Position.Y - torso.Size.Y / 2
		expect(bottom > WildLook.LegSize.Y / 2).toBe(true)

		local widest = 0
		for _ = 1, 30 do
			ClientHarness.advance(harness, 1 / 60)
			local drawing = assert(drawingOf("Wild1"), "expected the drawing")
			local function swing(leg: string): number
				local part = assert(drawing:FindFirstChild(leg), `expected {leg}`) :: BasePart
				return torso.CFrame:ToObjectSpace(part.CFrame).LookVector.Y
			end
			widest = math.max(widest, math.abs(swing("LegFrontLeft") - swing("LegFrontRight")))
			expect(swing("LegFrontLeft")).toBeCloseTo(swing("LegBackRight"), 3)
		end
		expect(widest > 0.3).toBe(true)
	end)

	it("drops the drawing of a wild beast that streams out", function()
		local model = wild("Wild1", 0)
		expect(drawingOf("Wild1")).never.toBeNil()

		model:Destroy()
		task.wait()

		expect(drawingOf("Wild1")).toBeNil()
		ClientHarness.advance(harness, 1)
	end)
end)
