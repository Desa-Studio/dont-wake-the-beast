--!strict
-- Tests for MapPieceView/Reach: only what the player can make out is in the world, and it all comes back
-- as they go (spec 003, T034).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local MapPieces = require(ReplicatedStorage.Shared.Config.MapPieces)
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
		ClientHarness.advance(harness, 1 / 60)
	end
end

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.mapPieces = MapPieces
	harness.ownPosition = Vector3.new(0, 3, 0)
	ctx = ClientHarness.boot(harness)
	task.wait()
	frames(400)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- Where the player is after a while at `place`.
local function goTo(place: Vector3)
	harness.ownPosition = place
	frames(400)
end

local function inside(stage: string, deep: number): Vector3
	return Vector3.new(0, 3, -(WorldLayout.biome(stage).start + deep))
end

local function isThere(name: string): boolean
	return (harness.viewRoot:FindFirstChild("LandmarkViews") :: Folder):FindFirstChild(name) ~= nil
end

describe("MapPieceView reach", function()
	it("draws from the base the base and Meadow, and nothing beyond", function()
		expect(isThere("Tortoise")).toBe(true)
		expect(isThere("Bull")).toBe(true)
		expect(isThere("CrocodileHead")).toBe(false)
		expect(isThere("Salamander")).toBe(false)
	end)

	it("brings the pieces back as the player goes on, and takes the ones behind", function()
		goTo(inside("Volcano", 50))
		expect(isThere("Salamander")).toBe(true)
		expect(isThere("PolarBear")).toBe(true)
		expect(isThere("Tortoise")).toBe(false)

		goTo(Vector3.new(0, 3, 0))
		expect(isThere("Tortoise")).toBe(true)
		expect(isThere("Salamander")).toBe(false)
	end)
end)

describe("MapPieceView reach and what goes with a piece", function()
	it("never leaves a cart on show floating without its stand", function()
		local together = { [true] = 0, [false] = 0 }
		for _, place in
			{
				Vector3.new(120, 3, -20),
				Vector3.new(-161, 3, 25),
				inside("Meadow", 340),
				inside("Swamp", 50),
			}
		do
			goTo(place)
			local views = harness.viewRoot:FindFirstChild("LandmarkViews") :: Folder
			local stands, carts = 0, 0
			for _, view in views:GetChildren() do
				stands += if view.Name == "CartStand" then 1 else 0
				carts += if string.match(view.Name, "^Cart%d$") then 1 else 0
			end
			expect({ place, carts }).toEqual({ place, stands })
			together[carts > 0] += 1
		end
		expect(together[true] > 0 and together[false] > 0).toBe(true)
	end)

	it(
		"gives a giant back its height when it goes out of sight halfway through a breath",
		function()
			local tall = MapPieces.Bull.Size.Y
			goTo(inside("Meadow", 200))
			goTo(inside("Volcano", 50))
			goTo(inside("Meadow", 200))
			local views = harness.viewRoot:FindFirstChild("LandmarkViews") :: Folder
			local body = (views:FindFirstChild("Bull") :: Model):FindFirstChild("Body") :: BasePart
			ctx.SceneryView.setDetail("Low")
			expect(body.Size.Y).toBeCloseTo(tall, 2)
		end
	)
end)

describe("MapPieceView reach of a film", function()
	it("draws also what stands around a visited place, and says when all of it is there", function()
		ctx.MapPieceView.visit(inside("Swamp", 340))
		expect(ctx.MapPieceView.isDressed()).toBe(false)
		-- Half a second: the film waits for it.
		frames(30)
		expect(ctx.MapPieceView.isDressed()).toBe(true)
		expect(isThere("CrocodileHead")).toBe(true)
		expect(isThere("Tortoise")).toBe(true)
		expect(isThere("Salamander")).toBe(false)

		local head = (harness.viewRoot:FindFirstChild("LandmarkViews") :: any).CrocodileHead
		local at = head.Body.Position
		expect(table.find(ctx.MapPieceView.around(at, 20), head.Body)).never.toBeNil()
		expect(table.find(ctx.MapPieceView.around(at + Vector3.xAxis * 400, 20), head.Body)).toBeNil()

		-- What lies under a beast is hidden, and hides nothing.
		head.Body.LocalTransparencyModifier = 1
		expect(table.find(ctx.MapPieceView.around(at, 20), head.Body)).toBeNil()

		ctx.MapPieceView.visit(nil)
		frames(400)
		expect(isThere("CrocodileHead")).toBe(false)
		expect(isThere("Tortoise")).toBe(true)
	end)
end)
