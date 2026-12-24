--!strict
-- Tests for the tantrum of a beast that gets away awake: its drawing throws it whatever it is made of, near
-- its body, and is on it in time; no more than three show at once.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Tantrums = require(ReplicatedStorage.Shared.Config.Tantrums)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local FakeSleeper = require(ReplicatedStorage.Tests.fakes.FakeSleeper)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local harness: ClientHarness.Harness

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	-- One with a model of its own; the rest are of blocks.
	harness.creatures = { meadow_uncommon = FakeSleeper }
	ClientHarness.boot(harness)
	task.wait()
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function play(seconds: number)
	for _ = 1, math.round(seconds * 60) do
		harness.frame:Fire(1 / 60)
	end
end

-- A beast of `species` that has just got away awake, its body and its drawing.
local function escape(species: string, offset: Vector3): (BasePart, Model)
	local model = ClientHarness.beast(harness, "Carried", offset)
	model:SetAttribute("Species", species)
	ClientHarness.check(harness)
	model:SetAttribute("Awake", true)
	model:SetAttribute("State", "Loose")
	task.wait()
	local views = assert(harness.viewRoot:FindFirstChild("BeastViews"), "no BeastViews folder")
	local drawing = assert(views:FindFirstChild(model.Name), "it is not drawn") :: Model
	return assert(model.PrimaryPart, "it has no body"), drawing
end

-- How far `drawing` goes over `body`, and to its side, at most in `seconds`.
local function reachOf(drawing: Model, body: BasePart, seconds: number): (number, number)
	local up, side = 0, 0
	for _ = 1, math.round(seconds * 30) do
		harness.frame:Fire(1 / 30)
		local way = drawing:GetPivot().Position - body.Position
		up = math.max(up, way.Y)
		side = math.max(side, Vector2.new(way.X, way.Z).Magnitude)
	end
	return up, side
end

describe("BeastView tantrum", function()
	for _, species in { "swamp_common", "meadow_uncommon" } do
		it(`has a {species} throw its own and end on its body`, function()
			local body, drawing = escape(species, Vector3.new(20, 0, 0))

			local up = reachOf(drawing, body, 1.2)
			expect(up).toBeGreaterThan(0.5)

			play(Tantrums.Kinds.Stomp.Seconds + 0.5)
			expect(drawing:GetPivot():FuzzyEq(body.CFrame, 1e-2)).toBe(true)
		end)
	end

	it("opens the eyes of one of blocks, which come shut", function()
		local _, drawing = escape("frost_common", Vector3.new(20, 0, 0))
		local lid = drawing:FindFirstChild("LeftEyeShut") :: BasePart
		local shut = lid.Size.Y

		play(0.1)
		expect(lid.Size.Y).toBeCloseTo(shut * 3, 2)
		expect(lid.Color).toEqual(Tantrums.Unrest.EyeColor)

		play(3)
		expect(lid.Size.Y).toBeCloseTo(shut * 3, 2)
	end)

	it("stays by a body that runs, and catches up with it", function()
		local body, drawing = escape("swamp_epic", Vector3.new(20, 0, 0))
		local farthest = 0
		for index = 1, 18 do
			-- As the server moves it: a place every fifth of a second, from the first second on.
			if index > 5 then
				body.CFrame += Vector3.new(0, 0, 2)
			end
			local _, side = reachOf(drawing, body, 0.2)
			farthest = math.max(farthest, side)
		end
		-- The glide of a running beast is a step behind its body on its own.
		expect(farthest).toBeLessThan(Tantrums.LeashStuds + 2.5)

		play(0.5)
		expect((drawing:GetPivot().Position - body.Position).Magnitude).toBeLessThan(0.05)
	end)
end)

describe("BeastView tantrums at once", function()
	it("shows three at once and only shakes the rest", function()
		for index = 1, Tantrums.MaxShown do
			escape("swamp_common", Vector3.new(20, 0, index * 10))
		end
		local body, drawing = escape("swamp_common", Vector3.new(20, 0, 60))

		local up, side = reachOf(drawing, body, 0.7)

		expect(up).toBeLessThan(0.01)
		expect(side).toBeGreaterThan(0.05)
		expect(side).toBeLessThanOrEqual(BeastLook.ShakeStuds + 1e-3)
	end)

	it("makes room for another once one is over", function()
		for index = 1, Tantrums.MaxShown do
			escape("swamp_common", Vector3.new(20, 0, index * 10))
		end
		play(3)
		local body, drawing = escape("swamp_common", Vector3.new(20, 0, 60))

		expect((reachOf(drawing, body, 0.7))).toBeGreaterThan(0.5)
	end)
end)

describe("BeastView eyes of one that wakes", function()
	it("gives an eye to one of blocks that has no lids", function()
		local _, drawing = escape("canyon_epic", Vector3.new(20, 0, 0))
		play(0.1)

		local eye = assert(drawing:FindFirstChild("OpenEye"), "expected an eye") :: BasePart
		expect(eye.Transparency).toBe(0)
	end)

	it("adds nothing to a creature, which has its own", function()
		local _, drawing = escape("meadow_uncommon", Vector3.new(20, 0, 0))
		play(0.1)

		expect(drawing:FindFirstChild("OpenEye")).toBeNil()
	end)
end)
