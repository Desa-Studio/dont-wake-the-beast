--!strict
-- Tests for GiantView: what of a giant that wakes up shows, when, and that nothing of it stays after (spec
-- 007, G1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Giant = require(ReplicatedStorage.Shared.Config.Giant)
local Looks = require(ReplicatedStorage.Shared.Config.GiantLooks)
local MapPieces = require(ReplicatedStorage.Shared.Config.MapPieces)
local Scenery = require(ReplicatedStorage.Shared.Config.Scenery)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local GiantSteps = require(ReplicatedStorage.Tests.client.GiantSteps)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local STEP = 1 / 20

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

local function frames(seconds: number)
	for _ = 1, math.ceil(seconds / STEP) do
		harness.clock:advance(STEP)
		harness.frame:Fire(STEP)
	end
end

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.mapPieces = MapPieces
	harness.ownPosition = GiantSteps.light()
	ctx = ClientHarness.boot(harness)
	task.wait()
	frames(1.5)
	-- The tags of what was just drawn arrive after a yield.
	task.wait()
	-- GiantSteps tells of a giant by the clock of a new harness.
	harness.clock:advance(1000 - harness.clock:now())
end)

afterEach(function()
	jest.restoreAllMocks()
	ClientHarness.destroy(harness)
end)

local function views(): Instance
	return assert(harness.viewRoot:FindFirstChild("GiantViews"), "expected the views of the giant")
end

local function count(name: string): number
	local found = 0
	for _, item in views():GetDescendants() do
		if item.Name == name then
			found += 1
		end
	end
	return found
end

-- The emitters that are on now, by name.
local function blowing(): { [string]: boolean }
	local on = {}
	for _, item in views():GetDescendants() do
		if item:IsA("ParticleEmitter") and item.Enabled then
			on[item.Name] = true
		end
	end
	return on
end

describe("GiantView", function()
	it("shows nothing while they sleep, and nothing once it is over", function()
		expect(views():FindFirstChild("GiantSpots")).toBeNil()
		GiantSteps.push(harness)
		frames(8)
		expect(views():FindFirstChild("GiantSpots")).never.toBeNil()
		ShopSteps.pushRaw(harness, {}, { "giant" })
		frames(Giant.EndSeconds)
		for _, name in { "GiantSpots", "GiantEye", "GiantBirds", "GiantWave" } do
			expect({ name, count(name) }).toEqual({ name, 0 })
		end
		expect(blowing()).toEqual({})
	end)

	it("puts a light on each of the six places where it is calmed", function()
		GiantSteps.push(harness)
		frames(0.2)
		for index, spot in Giant.Places.Bull.Spots do
			local beam = views():FindFirstChild(`Beam{index}`, true) :: BasePart
			expect(beam.Position.X).toBeCloseTo(spot.X)
			expect(beam.Position.Z).toBeCloseTo(spot.Y)
		end
	end)
end)

describe("GiantView and its eyes", function()
	it("opens as many eyes as it has, wider as the time goes by", function()
		GiantSteps.push(harness)
		frames(3)
		expect(count("GiantEye")).toBe(2)
		local before = count("Iris")
		expect(before > 0).toBe(true)
		frames(30)
		expect(count("Iris")).toBeGreaterThan(before)
	end)

	it("opens them out of the head, half a cube at most", function()
		GiantSteps.push(harness)
		frames(20)
		local folder = harness.viewRoot:FindFirstChild("LandmarkViews") :: Folder
		local bull = folder:FindFirstChild("Bull") :: Model
		local head = bull:GetPivot().Position.X
			+ MapPieces.Bull.Offset.X
			+ MapPieces.Bull.Size.X / 2
		local seen = 0
		for _, item in views():GetDescendants() do
			if item.Name == "Iris" and item:IsA("BasePart") then
				seen += 1
				expect(item.Position.X + item.Size.X / 2 <= head + 0.5).toBe(true)
			end
		end
		expect(seen).toBeGreaterThan(0)
	end)
end)

describe("GiantView from afar and before it wakes up", function()
	it("has no eyes while the giant itself is not drawn, and keeps its lights", function()
		local folder = harness.viewRoot:FindFirstChild("LandmarkViews") :: Folder
		(folder:FindFirstChild("Bull") :: Model).Parent = nil
		task.wait()
		GiantSteps.push(harness, { wakesAt = 960, endsAt = 1030 })
		frames(1)
		expect(count("GiantEye")).toBe(0)
		expect(views():FindFirstChild("GiantSpots")).never.toBeNil()
	end)

	it("sends its birds off as it stirs", function()
		GiantSteps.push(harness, { stirsAt = 1000, wakesAt = 1015, endsAt = 1075 })
		frames(1)
		expect(count("Wing")).toBe(2 * Looks.Birds.Count)
		frames(Looks.Birds.Seconds + 2)
		expect(count("Wing")).toBe(0)
	end)
end)

describe("GiantView and the breath", function()
	it("has it breathe deeper and faster than asleep, and as before once it is over", function()
		local folder = harness.viewRoot:FindFirstChild("LandmarkViews") :: Folder
		local body = (folder:FindFirstChild("Bull") :: Model):FindFirstChild("Body") :: BasePart
		local rest = MapPieces.Bull.Size.Y
		local function tallest(seconds: number): number
			local most = 0
			for _ = 1, seconds / STEP do
				frames(STEP)
				most = math.max(most, body.Size.Y / rest - 1)
			end
			return most
		end
		local asleep = Scenery.Breath.Bull.Rise
		GiantSteps.push(harness, { wakesAt = 960, endsAt = 1020 })
		expect(tallest(Scenery.Breath.Bull.Seconds)).toBeGreaterThan(asleep * 2)
		ShopSteps.pushRaw(harness, {}, { "giant" })
		frames(1)
		expect(tallest(Scenery.Breath.Bull.Seconds)).toBeCloseTo(asleep, 3)
	end)
end)

describe("GiantView for who asked for less motion", function()
	it("breathes as asleep and does not lurch, with its eyes and the lights", function()
		local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
		jest.spyOn(CameraShot, "isStill").mockReturnValue(true)
		local stirred = false
		jest.spyOn(ctx.SceneryView, "stir").mockImplementation(function(_names, stir)
			stirred = stirred or stir ~= nil
		end)
		GiantSteps.push(harness, { wakesAt = 960, endsAt = 1020 })
		frames(1)
		expect(count("GiantEye")).toBe(2)
		GiantSteps.push(harness, { ending = "Sneezed", endedAt = harness.clock:now() })
		frames(2)
		expect(count("GiantWave")).toBe(0)
		expect(stirred).toBe(false)
	end)
end)

describe("GiantView with the next giant", function()
	it("draws the second as it did the first, and nothing of the first", function()
		GiantSteps.push(harness, { ending = "Calmed", endedAt = 1000 })
		frames(2)
		GiantSteps.push(harness, {
			name = "Tortoise",
			stirsAt = 1002,
			wakesAt = 1017,
			endsAt = 1077,
		})
		frames(1)
		expect(count("Wing")).toBe(2 * Looks.Birds.Count)
		local spot = Giant.Places.Tortoise.Spots[1]
		local beam = views():FindFirstChild("Beam1", true) :: BasePart
		expect(beam.Position.X).toBeCloseTo(spot.X)
		expect(beam.Position.Z).toBeCloseTo(spot.Y)
	end)
end)

describe("GiantView at the end", function()
	-- Where the parts of the wave are along the map.
	local function fronts(): { number }
		local found = {}
		for _, item in views():GetChildren() do
			if item.Name == "GiantWave" and item:IsA("BasePart") then
				table.insert(found, item.Position.Z)
			end
		end
		table.sort(found)
		return found
	end

	it("sends a wave both ways that goes by every player and ends", function()
		harness.ownPosition = Vector3.new(0, 3, -1200)
		GiantSteps.push(harness, { ending = "Calmed", endedAt = 1000 })
		frames(0.3)
		local first = fronts()
		expect(#first).toBe(2)
		expect(blowing().Calmed).toBeNil()
		frames(0.4)
		expect(fronts()[1] < first[1]).toBe(true)
		local seen = false
		for _ = 1, 100 do
			frames(STEP)
			seen = seen or blowing().Calmed == true
		end
		expect(seen).toBe(true)
		frames(8)
		expect(fronts()).toEqual({})
		expect(blowing()).toEqual({})
	end)

	it("sneezes only once its nose itched, and shakes the camera then", function()
		local shake = jest.spyOn(ctx.Effects, "shake").mockImplementation(function() end)
		GiantSteps.push(harness, { ending = "Sneezed", endedAt = 1000 })
		frames(Giant.SneezeSeconds - 0.2)
		expect(fronts()).toEqual({})
		expect(shake).never.toHaveBeenCalled()
		frames(0.4)
		expect(#fronts() > 0).toBe(true)
		expect(shake).toHaveBeenCalledTimes(1)
	end)

	it("shows neither to who comes in long after", function()
		GiantSteps.push(harness, { ending = "Calmed", endedAt = 990 })
		frames(1)
		expect(fronts()).toEqual({})
	end)
end)

describe("GiantView and what flies as the wave goes by", function()
	it("is born clear of the camera: a leaf by the lens covers the screen", function()
		GiantSteps.push(harness, { ending = "Sneezed", endedAt = 1000 })
		frames(Giant.SneezeSeconds + 1)
		local air = views():FindFirstChild("GiantAir") :: BasePart
		local reach = (air.Position - harness.here) * Vector3.new(1, 0, 1)
		expect(reach.Magnitude - air.Size.Z / 2).toBeGreaterThan(15)
	end)
end)

describe("GiantView and the light", function()
	it("lays its dusk and takes it away, and never touches the sky nor the hour", function()
		local shares: { number } = {}
		local keepsSky = true
		local setLayer = ctx.AmbienceView.setLayer
		jest.spyOn(ctx.AmbienceView, "setLayer").mockImplementation(function(name, look, share)
			if name == "giant" then
				table.insert(shares, share)
				keepsSky = keepsSky and look ~= nil and look.KeepsSky == true
			end
			setLayer(name, look, share)
		end)
		GiantSteps.push(harness, { wakesAt = 960, endsAt = 1020 })
		frames(4)
		expect(shares[#shares]).toBeGreaterThan(0.2)
		GiantSteps.push(
			harness,
			{ wakesAt = 960, endsAt = 1020, ending = "Sneezed", endedAt = 1004 }
		)
		frames(14)
		ShopSteps.pushRaw(harness, {}, { "giant" })
		frames(4)
		expect(shares[#shares]).toBe(0)
		expect(keepsSky).toBe(true)
	end)
end)

describe("GiantView and the light as the wave goes by", function()
	it("goes from the dusk to the light of the wave without a jump", function()
		local last: number? = nil
		local most = 0
		jest.spyOn(ctx.AmbienceView, "setLayer")
			.mockImplementation(function(name: string, look: any, share: number)
				if name == "giant" then
					-- How far it takes the light of the place, in the number that differs the most.
					local pull = share * (look.Brightness - 2.5)
					most = math.max(most, math.abs(pull - (last or pull)))
					last = pull
				end
			end)
		GiantSteps.push(harness, { wakesAt = 960, endsAt = 1020 })
		frames(4)
		GiantSteps.push(harness, { ending = "Calmed", endedAt = harness.clock:now() })
		frames(6)
		expect(most).toBeLessThan(0.12)
	end)
end)

describe("GiantView in Low", function()
	it(
		"keeps the lights and the eyes, and nothing that flies, shakes or crosses the map",
		function()
			local shake = jest.spyOn(ctx.Effects, "shake").mockImplementation(function() end)
			ctx.GiantView.setDetail("Low")
			GiantSteps.push(harness, { stirsAt = 1000, wakesAt = 1002, endsAt = 1062 })
			frames(1)
			expect(count("Wing")).toBe(0)
			frames(20)
			expect(count("GiantEye")).toBe(2)
			expect(views():FindFirstChild("GiantSpots")).never.toBeNil()
			expect(blowing()).toEqual({})
			GiantSteps.push(harness, { ending = "Sneezed", endedAt = harness.clock:now() })
			frames(2)
			expect(count("GiantWave")).toBe(0)
			expect(shake).never.toHaveBeenCalled()
		end
	)
end)
