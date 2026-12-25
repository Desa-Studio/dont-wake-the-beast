--!strict
-- Tests for SceneryView: the giants breathe where they stand, each stage has its own air and nothing
-- moves with the effects at their lowest (spec 003, T033).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local MapPieces = require(ReplicatedStorage.Shared.Config.MapPieces)
local Scenery = require(ReplicatedStorage.Shared.Config.Scenery)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

local function frames(count: number)
	for _ = 1, count do
		harness.clock:advance(1 / 20)
		harness.frame:Fire(1 / 20)
	end
end

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.mapPieces = MapPieces
	harness.ownPosition = Vector3.new(0, 3, 0)
	ctx = ClientHarness.boot(harness)
	task.wait()
	frames(60)
	-- The tags of what was just drawn arrive after a yield.
	task.wait()
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function bodyOf(name: string): BasePart
	local views = harness.viewRoot:FindFirstChild("LandmarkViews") :: Folder
	return (views:FindFirstChild(name) :: Model):FindFirstChild("Body") :: BasePart
end

-- The tallest and the shortest that `part` gets in one breath of the piece `name`.
local function breathOf(name: string, part: BasePart): (number, number)
	local least = math.huge
	local most = 0
	for _ = 1, math.ceil(Scenery.Breath[name].Seconds * 20) do
		frames(1)
		least = math.min(least, part.Size.Y)
		most = math.max(most, part.Size.Y)
	end
	return least, most
end

local function shownAirs(): { string }
	local views = harness.viewRoot:FindFirstChild("SceneryViews") :: Folder
	local names = {}
	for _, emitter in (views:FindFirstChild("Air") :: BasePart):GetChildren() do
		if emitter:IsA("ParticleEmitter") and emitter.Enabled then
			table.insert(names, emitter.Name)
		end
	end
	return names
end

describe("SceneryView giants", function()
	it("makes a giant near the player breathe, with its feet where they are", function()
		local body = bodyOf("Tortoise")
		local tall, foot = MapPieces.Tortoise.Size.Y, body.Position.Y - body.Size.Y / 2
		local least, most = breathOf("Tortoise", body)

		expect(least).toBeCloseTo(tall, 1)
		expect(most).toBeCloseTo(tall * (1 + Scenery.Breath.Tortoise.Rise), 1)
		-- What stands on the ground stays there: its lowest point barely moves.
		expect(math.abs(body.Position.Y - body.Size.Y / 2 - foot) < 0.2).toBe(true)
	end)

	it("leaves alone a giant far from the player", function()
		harness.ownPosition = Vector3.new(0, 3, 260)
		frames(5)
		local least, most = breathOf("Bull", bodyOf("Bull"))
		expect(most).toBe(least)
	end)

	it("keeps still with the effects at their lowest, and moves again after", function()
		local body = bodyOf("Tortoise")
		frames(20)
		ctx.SceneryView.setDetail("Low")
		local least, most = breathOf("Tortoise", body)
		expect(most).toBe(least)
		expect(most).toBeCloseTo(MapPieces.Tortoise.Size.Y, 3)

		ctx.SceneryView.setDetail("High")
		least, most = breathOf("Tortoise", body)
		expect(most > least).toBe(true)
	end)
end)

describe("SceneryView life", function()
	it("flies butterflies over the flowers of Meadow, near the player, and nowhere else", function()
		local views = harness.viewRoot:FindFirstChild("SceneryViews") :: Folder
		local function flying(): { BasePart }
			local wings = {}
			for _, wing in views:GetChildren() do
				if wing:IsA("BasePart") and wing.Name == "Wing" and wing.Transparency < 1 then
					table.insert(wings, wing)
				end
			end
			return wings
		end
		expect(#flying()).toBe(0)

		local place = Vector3.new(0, 3, -(WorldLayout.biome("Meadow").start + 100))
		harness.ownPosition = place
		frames(3)
		local wings = flying()
		expect(#wings).toBe(2 * Scenery.Butterflies.Count)
		for _, wing in wings do
			expect((wing.Position - place).Magnitude < 80).toBe(true)
		end

		ctx.SceneryView.setDetail("Low")
		expect(#flying()).toBe(0)
	end)
end)

describe("SceneryView auroras", function()
	it("waves the curtains of light over Frost, and only there", function()
		local views = harness.viewRoot:FindFirstChild("SceneryViews") :: Folder
		expect(views:FindFirstChild("FrostAurora")).toBeNil()

		harness.ownPosition = Vector3.new(0, 3, -(WorldLayout.biome("Frost").start + 50))
		frames(2)
		local aurora = assert(views:FindFirstChild("FrostAurora"), "expected the auroras")
		local light = aurora:FindFirstChildWhichIsA("BasePart") :: BasePart
		local before = light.Position
		frames(20)
		expect(light.Position == before).toBe(false)
		expect(#aurora:GetChildren() < 400).toBe(true)

		harness.ownPosition = Vector3.new(0, 3, 0)
		frames(2)
		expect(views:FindFirstChild("FrostAurora")).toBeNil()
	end)
end)

describe("SceneryView air", function()
	it("shows the air of the stage where the player is, and none in the base", function()
		frames(5)
		expect(shownAirs()).toEqual({})
		for _, biome in WorldLayout.biomes() do
			harness.ownPosition = Vector3.new(0, 3, -(WorldLayout.biome(biome).start + 30))
			frames(5)
			expect(shownAirs()).toEqual({ biome })
		end
		ctx.SceneryView.setDetail("Low")
		frames(5)
		expect(shownAirs()).toEqual({})
	end)

	it("has none while a weather falls, and has it again after", function()
		harness.ownPosition = Vector3.new(0, 3, -(WorldLayout.biome("Frost").start + 30))
		ctx.SceneryView.hushAir(true)
		frames(5)
		expect(shownAirs()).toEqual({})
		ctx.SceneryView.hushAir(false)
		frames(5)
		expect(shownAirs()).toEqual({ "Frost" })
	end)
end)
