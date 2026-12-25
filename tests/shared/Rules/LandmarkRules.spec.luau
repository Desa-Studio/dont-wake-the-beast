--!strict
-- Tests for LandmarkRules: where the fixed pieces of the map are solid, and that nothing the seed
-- places ends up in one (spec 003, M02).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local Config = require(ReplicatedStorage.Shared.Config.World)
local Landmarks = require(ReplicatedStorage.Shared.Config.Landmarks)
local MapPieces = require(ReplicatedStorage.Shared.Config.MapPieces)
local LandmarkRules = require(ReplicatedStorage.Shared.Rules.LandmarkRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ZoneRules = require(ReplicatedStorage.Shared.Rules.ZoneRules)
local Landmark = require(ReplicatedStorage.Shared.Types.Landmark)
local MapPiece = require(ReplicatedStorage.Shared.Types.MapPiece)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local SEEDS = 20
-- The share of the seeds with which a lantern of the field has to find its place clear.
local MOSTLY = 0.6
-- Two that only touch do not overlap, whatever the precision of their numbers.
local TOUCH = 0.001

local function place(piece: string, at: Vector3, turn: number): Landmark.Landmark
	return { Piece = piece, At = at, Turn = turn, Scale = 1 }
end

local POST: MapPiece.MapPiece = {
	MeshId = "rbxassetid://1",
	Size = Vector3.new(2, 8, 6),
	Offset = Vector3.new(0, 4, 0),
	GlowMeshId = "",
	GlowSize = Vector3.zero,
	GlowOffset = Vector3.zero,
	TextureId = "",
	Tinted = false,
	Solids = { { Center = Vector3.new(5, 4, 0), Size = Vector3.new(2, 8, 6) } },
	Room = 0,
	Quiet = false,
}

-- `POST` with other fields.
local function post(fields: { [string]: any }): MapPiece.MapPiece
	local piece: any = table.clone(POST)
	for name, value in fields do
		piece[name] = value
	end
	return piece
end

-- Whether `zone` and the ground of `box` overlap.
local function overlaps(zone: WorldLayout.Zone, box: LandmarkRules.Box): boolean
	return math.abs(zone.center.x - box.center.X) < (zone.size.x + box.size.X) / 2 - TOUCH
		and math.abs(zone.center.z - box.center.Z) < (zone.size.z + box.size.Z) / 2 - TOUCH
end

-- The ground between the wall of the plaza and the front of the stalls of the market, out to its side wall.
local function behindStalls(): WorldLayout.Zone
	local left, right, front = -WorldLayout.rowWidth() / 2, -math.huge, -math.huge
	for _, landmark in Landmarks do
		if string.match(landmark.Piece, "^Stall") then
			for _, box in LandmarkRules.boxes({ landmark }, MapPieces) do
				right = math.max(right, box.center.X + box.size.X / 2)
				front = math.max(front, box.center.Z + box.size.Z / 2)
			end
		end
	end
	local back = -Config.PlazaDepth
	return {
		center = { x = (left + right) / 2, z = (back + front) / 2 },
		size = { x = right - left, z = front - back },
	}
end

describe("LandmarkRules and the market", function()
	it("leaves no room for a player behind the stalls nor between two of them", function()
		local market = behindStalls()
		-- A small character is a stud wide: this far from everything, its middle fits.
		local solids = ZoneRules.grown(LandmarkRules.solids(nil, Landmarks, MapPieces), 0.5)
		local wide, deep = market.size.x / 2 - 0.5, market.size.z / 2 - 0.5
		local holes = 0
		for x = market.center.x - wide, market.center.x + wide, 0.5 do
			for z = market.center.z - deep, market.center.z + deep, 0.5 do
				holes += if ZoneRules.isClear({ x = x, z = z }, solids) then 1 else 0
			end
		end
		expect(holes).toBe(0)
	end)
end)

describe("LandmarkRules.boxes", function()
	it("turns the boxes of a piece with it", function()
		local pieces = { Post = POST }

		local still = LandmarkRules.boxes({ place("Post", Vector3.new(0, 1, -30), 0) }, pieces)
		local turned = LandmarkRules.boxes({ place("Post", Vector3.new(0, 1, -30), 1) }, pieces)

		expect(still).toEqual({
			{ center = Vector3.new(5, 5, -30), size = Vector3.new(2, 8, 6) },
		})
		expect(#turned).toBe(1)
		expect((turned[1].center - Vector3.new(0, 5, -35)).Magnitude < 0.001).toBe(true)
		expect((turned[1].size - Vector3.new(6, 8, 2)).Magnitude < 0.001).toBe(true)
	end)

	it("gives none for a piece past the walls, where nobody goes", function()
		local beyond = { place("Post", Vector3.new(0, 0, Config.PlotDepth + 20), 0) }
		expect(LandmarkRules.boxes(beyond, { Post = POST })).toEqual({})
	end)
end)

describe("LandmarkRules in a biome", function()
	it("keeps the beasts from sleeping 30 studs before and behind a quiet piece", function()
		local pieces = { Skull = post({ Quiet = true }), Post = POST }
		local list = {
			place("Skull", Vector3.new(10, 0, -200), 1),
			place("Post", Vector3.new(0, 0, -250), 0),
			place("Skull", Vector3.new(0, 0, -600), 0),
		}

		local zones = LandmarkRules.quiet("Meadow", list, pieces)

		expect(#zones).toBe(1)
		expect(zones[1].center.x).toBeCloseTo(10, 3)
		expect(zones[1].size.x).toBeCloseTo(6, 3)
		expect(zones[1].size.z).toBeCloseTo(62, 3)
	end)

	it("gives the solid ground of the biome and what is planted in its field", function()
		local pieces = { Flower = post({ Room = 3, Solids = {} }), Post = POST }
		local list = {
			place("Flower", Vector3.new(10, 0, -200), 0),
			place("Post", Vector3.new(0, 0, -250), 0),
			place("Flower", Vector3.new(0, 0, -500), 0),
			place("Post", Vector3.new(0, 0, -520), 0),
		}

		expect(LandmarkRules.field("Meadow", list, pieces)).toEqual({ list[1] })
		expect(LandmarkRules.solids("Meadow", list, pieces)).toEqual({
			{ center = { x = 5, z = -250 }, size = { x = 2, z = 6 } },
		})
	end)
end)

describe("LandmarkRules.of", function()
	it("leaves out what stands in a biome the world lacks", function()
		local list = {
			place("Post", Vector3.new(0, 0, -30), 0),
			place("Post", Vector3.new(0, 0, -463), 0),
			place("Post", Vector3.new(0, 0, -863), 0),
		}
		local function without(...: string): WorldLayout.BiomeTable
			local biomes = table.clone(Biomes)
			for _, name in { ... } do
				biomes[name] = nil
			end
			return biomes
		end

		expect(#LandmarkRules.of(list)).toBe(3)
		expect(#LandmarkRules.of(list, without("Canyon", "Frost", "Volcano"))).toBe(2)
		expect(#LandmarkRules.of(list, without("Swamp", "Canyon", "Frost", "Volcano"))).toBe(1)
	end)
end)

describe("Config/Landmarks", function()
	it("names pieces that exist, in quarter turns", function()
		for _, landmark in Landmarks do
			expect(MapPieces[landmark.Piece]).toBeDefined()
			expect(table.find({ 0, 1, 2, 3 }, landmark.Turn)).toBeDefined()
			expect(MapPieces[landmark.Piece].Tinted).toBe(landmark.Tint ~= nil)
		end
	end)

	it("puts a pen on every plot and a gate at the start of every biome", function()
		local pens, gates = {}, {}
		for _, landmark in Landmarks do
			if landmark.Piece == "Pen" then
				pens[landmark.At.X] = true
			elseif string.sub(landmark.Piece, 1, 4) == "Gate" then
				gates[string.sub(landmark.Piece, 5)] = landmark.At
			end
		end
		for index = 1, Config.PlotCount do
			expect(pens[WorldLayout.plot(index).origin.x]).toBe(true)
		end
		for _, name in WorldLayout.biomes() do
			expect(gates[name]).toEqual(Vector3.new(0, 0, -WorldLayout.biome(name).start - 3))
		end
	end)
end)

describe("Config/Landmarks and the plots", function()
	it("keeps the spots of a plot and the way out to Meadow clear", function()
		local clear: { WorldLayout.Zone } = {}
		for index = 1, Config.PlotCount do
			local plot = WorldLayout.plot(index)
			table.insert(clear, plot.delivery)
			table.insert(clear, plot.plate)
			table.insert(clear, { center = plot.pen, size = plot.penSize })
			table.insert(clear, { center = plot.cart, size = plot.cartSize })
			table.insert(clear, { center = plot.treadmill, size = plot.treadmillSize })
			-- The way in, 34 wide (M03).
			table.insert(clear, { center = { x = plot.origin.x, z = 2 }, size = { x = 34, z = 8 } })
		end
		table.insert(clear, { center = { x = 0, z = -41 }, size = { x = 40, z = 78 } })

		local met = {}
		for _, box in LandmarkRules.boxes(Landmarks, MapPieces) do
			for _, zone in clear do
				if overlaps(zone, box) then
					table.insert(
						met,
						`{box.center} of {box.size} over {zone.center.x}, {zone.center.z}`
					)
				end
			end
		end
		expect(table.concat(met, "; ")).toBe("")
	end)
end)

-- How far apart two boxes are along the axis that keeps them apart, when they face each other along the
-- other one; nil when they do not.
local function gapOf(a: WorldLayout.Zone, b: WorldLayout.Zone): number?
	local x = math.abs(a.center.x - b.center.x) - (a.size.x + b.size.x) / 2
	local z = math.abs(a.center.z - b.center.z) - (a.size.z + b.size.z) / 2
	return if math.min(x, z) < 0 then math.max(x, z) else nil
end

describe("Config/Landmarks of Swamp", function()
	it("leaves no gap that looks like a way and is too narrow for a character", function()
		local solids = LandmarkRules.solids("Swamp", Landmarks, MapPieces)
		local narrow = {}
		for index, solid in solids do
			for other = index + 1, #solids do
				local gap = gapOf(solid, solids[other])
				if gap and gap > TOUCH and gap <= 2 then
					table.insert(narrow, `{gap} by {solid.center.x}, {solid.center.z}`)
				end
			end
		end
		expect(table.concat(narrow, "; ")).toBe("")
	end)
end)

describe("Config/Landmarks and what the seed lays", function()
	it("has nothing solid where the seed puts a beast, mud, a rock or a patrol", function()
		local boxes = LandmarkRules.boxes(Landmarks, MapPieces)
		local met = {}
		for seed = 1, SEEDS do
			for _, biome in WorldLayout.biomes() do
				local laid: { [string]: { WorldLayout.Zone } } = {
					mud = SpawnRules.mud(seed, biome),
					rock = SpawnRules.rocks(seed, biome),
					lane = SpawnRules.lanes(seed, biome),
					beast = {},
				}
				for _, spawn in SpawnRules.points(seed, biome) do
					table.insert(laid.beast, { center = spawn.point, size = { x = 4, z = 4 } })
				end
				for kind, zones in laid do
					for _, zone in zones do
						for _, box in boxes do
							if overlaps(zone, box) then
								table.insert(met, `{kind} of {biome}, seed {seed}, on {box.center}`)
							end
						end
					end
				end
			end
		end
		expect(table.concat(met, "; ")).toBe("")
	end)
end)

describe("Config/Landmarks and the potholes", function()
	it("lets no beast sleep by a skull or on the way through what stands over the path", function()
		for _, biome in WorldLayout.biomes() do
			local quiet = LandmarkRules.quiet(biome, Landmarks, MapPieces)
			for seed = 1, SEEDS do
				for _, spawn in SpawnRules.points(seed, biome) do
					expect(ZoneRules.isClear(spawn.point, quiet)).toBe(true)
				end
			end
		end
	end)

	it("covers a hole only with the foot of a gate", function()
		local others: { Landmark.Landmark } = {}
		for _, landmark in Landmarks do
			if string.match(landmark.Piece, "^Gate") == nil then
				table.insert(others, landmark)
			end
		end
		local covered: { [string]: boolean } = {}
		for _, biome in WorldLayout.biomes() do
			local fixed = LandmarkRules.solids(biome, others, MapPieces)
			for seed = 1, SEEDS do
				for _, hole in SpawnRules.potholes(seed, biome) do
					for _, zone in fixed do
						if not ZoneRules.isApart(hole, { zone }) then
							covered[`{biome} {zone.center.x} {zone.center.z}`] = true
						end
					end
				end
			end
		end
		expect(covered).toEqual({})
	end)
end)

-- All that `seed` lays on the ground of `biome`.
local function laid(seed: number, biome: string): { WorldLayout.Zone }
	local zones: { WorldLayout.Zone } = {}
	local lays: { (seed: number, biome: string) -> { WorldLayout.Zone } } =
		{ SpawnRules.rocks, SpawnRules.lanes, SpawnRules.mud, SpawnRules.potholes }
	for _, lay in lays do
		for _, zone in lay(seed, biome) do
			table.insert(zones, zone)
		end
	end
	return zones
end

-- The lantern of Frost between two rows of potholes: its lamp hangs away from the path.
local OUTWARD = Vector3.new(-13, 0, -1605)

describe("Config/Landmarks by the path", function()
	it("hangs no lamp over the path, where it would hide who walks by its edge", function()
		local across: { [string]: boolean } = {}
		local lanterns = 0
		for _, landmark in Landmarks do
			-- The two of the plaza stand far from where anybody walks.
			if string.match(landmark.Piece, "Lantern$") and WorldLayout.biomeAt(landmark.At.Z) then
				lanterns += 1
				local lamp = MapPieces[landmark.Piece].GlowOffset
				local side = LandmarkRules.frameOf(landmark):VectorToWorldSpace(lamp)
				if math.abs(side.X) > math.abs(side.Z) and landmark.At ~= OUTWARD then
					across[`{landmark.Piece} {landmark.At}`] = true
				end
			end
		end
		expect(across).toEqual({})
		expect(lanterns).toBeGreaterThan(0)
	end)

	it("finds every lantern of the field a place most of the times", function()
		local rare: { [string]: number } = {}
		for _, biome in WorldLayout.biomes() do
			local planted: { [Landmark.Landmark]: number } = {}
			for seed = 1, SEEDS do
				local taken = laid(seed, biome)
				for _, landmark in LandmarkRules.field(biome, Landmarks, MapPieces) do
					if string.match(landmark.Piece, "Lantern$") then
						local fits = LandmarkRules.fits(landmark, MapPieces, taken)
						planted[landmark] = (planted[landmark] or 0) + (if fits then 1 else 0)
					end
				end
			end
			for landmark, times in planted do
				if times < SEEDS * MOSTLY then
					rare[`{landmark.Piece} {landmark.At}`] = times
				end
			end
		end
		expect(rare).toEqual({})
	end)
end)

describe("LandmarkRules.fits", function()
	-- A post at the origin with a lamp 5 studs to the east of it, and 5 to the north once turned.
	local pieces = {
		Post = post({
			Room = 1,
			GlowMeshId = "rbxassetid://2",
			GlowSize = Vector3.new(3, 3, 2),
			GlowOffset = Vector3.new(5, 8, 0),
		}),
	}
	local function zone(x: number, z: number): { WorldLayout.Zone }
		return { { center = { x = x, z = z }, size = { x = 1, z = 1 } } }
	end

	it("refuses what lies round the post or under its lamp, turned as it is", function()
		local straight, turned = place("Post", Vector3.zero, 0), place("Post", Vector3.zero, 1)
		expect(LandmarkRules.fits(straight, pieces, {})).toBe(true)
		expect(LandmarkRules.fits(straight, pieces, zone(1, 1))).toBe(false)
		expect(LandmarkRules.fits(straight, pieces, zone(6.4, 0))).toBe(false)
		expect(LandmarkRules.fits(straight, pieces, zone(0, -5))).toBe(true)
		expect(LandmarkRules.fits(turned, pieces, zone(0, -6.4))).toBe(false)
		expect(LandmarkRules.fits(turned, pieces, zone(5, 0))).toBe(true)
	end)
end)
