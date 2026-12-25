--!strict
-- Tests for Place: a mother who sits, or gets up, and has the player walk into her gives way, but never
-- through what is solid (spec 009, L).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local Workspace = game:GetService("Workspace")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Place = require(StarterPlayer.StarterPlayerScripts.Client.Controllers.GuardView.Place)

local afterEach = JestGlobals.afterEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local SIZE = Vector3.new(6, 8, 12)
-- In Canyon, far from the walls and from every fixed piece.
local HER = Vector3.new(0, 0, -1000)

local biomes: { Model } = {}

afterEach(function()
	for _, biome in biomes do
		biome:Destroy()
	end
	table.clear(biomes)
end)

-- A rock of `size` in the map, `off` from where she sits.
local function rock(off: Vector3, size: Vector3): Vector3
	local made, part = Instance.new("Model"), Instance.new("Part")
	part.Name, part.Anchored, part.Size, part.Position = "Rock", true, size, HER + off
	part.Parent, made.Parent = made, Workspace
	CollectionService:AddTag(made, "Biome")
	table.insert(biomes, made)
	return part.Position
end

-- The player walks from `from` to `to`, both off her, in a second, and she sits; returns where she ends and
-- the most she moved in one frame.
local function walkInto(from: Vector3, to: Vector3): (Vector3, number)
	local place, most = Place.new(HER), 0
	for frame = 1, 60 do
		local before = place.at
		Place.move(place, {
			size = SIZE,
			target = HER,
			prey = HER + from:Lerp(to, frame / 60),
			runs = false,
			turns = true,
			seconds = 1 / 60,
		})
		most = math.max(most, (place.at - before).Magnitude)
	end
	return place.at, most
end

describe("Place of one who sits", function()
	it("gives way to who walks into her", function()
		local at = walkInto(Vector3.new(0, 0, 14), Vector3.new(0, 0, 2))
		expect(at.Z < HER.Z - 5).toBe(true)
	end)

	it("goes round the edge of a rock, and does not jump there", function()
		local size = Vector3.new(10, 6, 6)
		local middle = rock(Vector3.new(6, 0, -10), size)
		local at, most = walkInto(Vector3.new(0, 0, 14), Vector3.new(0, 0, 4))
		local off = (at - middle):Abs()
		expect(off.X > size.X / 2 + 2.9 or off.Z > size.Z / 2 + 2.9).toBe(true)
		expect((at - (HER + Vector3.new(0, 0, 4))).Magnitude > SIZE.Z / 2).toBe(true)
		expect(most < 1.5).toBe(true)
	end)

	it("slides along a wall of rock behind her", function()
		rock(Vector3.new(0, 0, -17), Vector3.new(80, 6, 20))
		local at = walkInto(Vector3.new(0, 0, 14), Vector3.new(0, 0, 2))
		-- The rock starts 7 behind her, and she is 6 wide.
		expect(at.Z >= HER.Z - 4.01).toBe(true)
		expect(math.abs(at.X) > 4).toBe(true)
	end)

	it("stays where she is with nowhere to go", function()
		rock(Vector3.new(0, 0, -17), Vector3.new(80, 6, 20))
		rock(Vector3.new(-14, 0, 0), Vector3.new(20, 6, 40))
		rock(Vector3.new(14, 0, 0), Vector3.new(20, 6, 40))
		local at = walkInto(Vector3.new(0, 0, 14), Vector3.new(0, 0, 2))
		expect(math.abs(at.X) < 1.01).toBe(true)
		expect(at.Z >= HER.Z - 1.01).toBe(true)
	end)
end)
