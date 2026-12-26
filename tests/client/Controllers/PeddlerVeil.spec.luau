--!strict
-- Tests for how the night peddler and his cart let who stops by him see themselves (spec 012, BF): with their back to
-- him the camera is inside the cart.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Peddler)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local PeddlerScene = require(ReplicatedStorage.Tests.client.PeddlerScene)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- The middle of the circle of who buys, which is in front of him, towards the plots.
local STOP = Config.At + Config.Circle

local harness: ClientHarness.Harness

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ClientHarness.boot(harness)
	PeddlerScene.open(harness, 5000)
	PeddlerScene.toHim(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- How see-through the part `name` is with the camera `back` studs from the player towards him, `up` over the ground
-- and `side` to their right, once it had time to change.
local function seenThrough(name: string, back: number, up: number, side: number?): number
	harness.here = Vector3.new(STOP.X + (side or 0), up, STOP.Y - back)
	for _ = 1, 10 do
		ClientHarness.advance(harness, 0.1)
	end
	local part = harness.viewRoot:FindFirstChild(name, true)
	assert(part and part:IsA("BasePart"), `expected {name}`)
	return part.LocalTransparencyModifier
end

describe("The night peddler between the camera and who stops by him", function()
	it("goes nearly all of it with the camera inside his cart, and is back after it", function()
		expect(seenThrough("Awning", 11.5, 7)).toBeGreaterThan(0.9)
		expect(seenThrough("Bed", 11.5, 7)).toBeGreaterThan(0.9)

		-- From the front, as they come.
		expect(seenThrough("Awning", -12, 7)).toBe(0)
		expect(seenThrough("Bed", -12, 7)).toBe(0)
	end)

	it("lets them be seen from behind the cart", function()
		expect(seenThrough("Back", 22, 11)).toBeGreaterThan(0.5)
	end)

	it("keeps him whole while only the cart is in the way", function()
		-- He is at the other side of the shaft.
		seenThrough("Back", 11.5, 7, 4)
		expect(seenThrough("Belly", 11.5, 7, 4)).toBe(0)
	end)

	it("stays whole over their head, from the side and for who is far", function()
		expect(seenThrough("Awning", 3, 24)).toBe(0)
		expect(seenThrough("Bed", 0, 7, -12)).toBe(0)
		harness.ownPosition = Vector3.new(0, 3, 300)
		expect(seenThrough("Bed", -300, 7)).toBe(0)
	end)
end)

describe(
	"The sign of the night peddler between the camera and who stands in front of it",
	function()
		-- With the camera `back` studs from the player towards the sign, `up` over the ground: how see-through its board
		-- is, and whether what is written on it shows.
		local function look(back: number, up: number): (number, boolean, boolean)
			harness.ownPosition = Vector3.new(Config.Post.X, 3, Config.Post.Y + 6)
			harness.here = Vector3.new(Config.Post.X, up, Config.Post.Y + 6 - back)
			for _ = 1, 10 do
				ClientHarness.advance(harness, 0.1)
			end
			local post =
				assert(harness.viewRoot:FindFirstChild("PeddlerPost", true), "expected the sign")
			local board = post:FindFirstChild("Board") :: BasePart
			local sign = post:FindFirstChild("Sign", true) :: SurfaceGui
			local floating = post:FindFirstChild("Floating", true) :: BillboardGui
			return board.LocalTransparencyModifier, sign.Enabled, floating.Enabled
		end

		it("lets them be seen from right behind it, and is whole again from the front", function()
			local gone, isRead, floats = look(13, 8)
			expect(gone).toBeGreaterThan(0.5)
			expect({ isRead, floats }).toEqual({ false, false })

			gone, isRead, floats = look(-12, 8)
			expect(gone).toBe(0)
			expect({ isRead, floats }).toEqual({ true, true })
		end)
	end
)

describe("The night peddler in the way for who wants less motion", function()
	it("goes and comes back at once", function()
		local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
		jest.spyOn(CameraShot, "isStill").mockReturnValue(true)
		ClientHarness.advance(harness, 0)
		harness.here = Vector3.new(STOP.X, 7, STOP.Y - 11.5)
		ClientHarness.advance(harness, 0.01)
		local bed = harness.viewRoot:FindFirstChild("Bed", true) :: BasePart
		expect(bed.LocalTransparencyModifier).toBeGreaterThan(0.9)
	end)
end)
