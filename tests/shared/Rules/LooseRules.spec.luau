--!strict
-- Tests for LooseRules: how long a loose beast lasts and how an awake one runs inside the map.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Trip = require(ReplicatedStorage.Shared.Config.Trip)
local Creatures = require(ReplicatedStorage.Shared.Config.Creatures)
local Landmarks = require(ReplicatedStorage.Shared.Config.Landmarks)
local MapPieces = require(ReplicatedStorage.Shared.Config.MapPieces)
local LandmarkRules = require(ReplicatedStorage.Shared.Rules.LandmarkRules)
local LooseRules = require(ReplicatedStorage.Shared.Rules.LooseRules)
local SizeRules = require(ReplicatedStorage.Shared.Rules.SizeRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ZoneRules = require(ReplicatedStorage.Shared.Rules.ZoneRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- A box so big that nothing in these tests reaches its edge, and one of 200 studs around 0.
local BIG: LooseRules.Ground = {
	bounds = { center = { x = 0, z = 0 }, size = { x = 10000, z = 10000 } },
	outside = {},
	rocks = {},
}
local BOX: LooseRules.Ground = {
	bounds = { center = { x = 0, z = 0 }, size = { x = 200, z = 200 } },
	outside = {},
	rocks = {},
}

describe("LooseRules", function()
	it("expires 10 s after the escape", function()
		expect(LooseRules.expiresAt(1000)).toBe(1010)
		expect(LooseRules.expiresAt(1000, "meadow_common")).toBe(1010)
		-- A Legendary gives the whole server the time to get there.
		expect(LooseRules.expiresAt(1000, "swamp_legendary")).toBe(1030)
	end)

	it("runs 10 studs per second along its heading", function()
		local at, heading = LooseRules.run({ x = 0, z = 0 }, { x = 1, z = 0 }, 1, BIG)

		expect(at).toEqual({ x = 10, z = 0 })
		expect(heading).toEqual({ x = 1, z = 0 })
	end)

	it("turns back at the edge and never leaves the bounds", function()
		local at, heading = LooseRules.run({ x = 95, z = 0 }, { x = 1, z = 0 }, 1, BOX)

		expect(at).toEqual({ x = 95, z = 0 })
		expect(heading).toEqual({ x = -1, z = 0 })
		local far = LooseRules.run({ x = -90, z = 50 }, { x = -0.6, z = 0.8 }, 100, BOX)
		expect(WorldLayout.inRectangle(far, BOX.bounds.center, BOX.bounds.size)).toBe(true)
	end)

	it("gives the same unit heading for the same seed", function()
		local first = LooseRules.heading(Random.new(7))
		local second = LooseRules.heading(Random.new(7))

		expect(first).toEqual(second)
		expect(math.abs(first.x ^ 2 + first.z ^ 2 - 1) < 1e-9).toBe(true)
	end)
end)

describe("LooseRules around who lost the beast", function()
	it("heads within its spread of the way it runs off", function()
		local rng = Random.new(7)
		local narrowest = math.cos(math.rad(Trip.LooseSpreadDegrees))
		local left, right = false, false
		for _ = 1, 200 do
			local heading = LooseRules.heading(rng, { x = 0, z = -1 })
			expect(-heading.z >= narrowest - 1e-9).toBe(true)
			left, right = left or heading.x < 0, right or heading.x > 0
		end
		expect(left and right).toBe(true)
	end)

	it("lands diagonally ahead of who lost it, on the side asked, and runs off that way", function()
		local reach = Trip.LooseDropStuds * math.sqrt(0.5)
		for _, side in { 1, -1 } do
			local at, away = LooseRules.escape({ x = 0, z = 0 }, { x = 0, z = -1 }, side, BIG)
			expect({ math.abs(at.x - side * reach) < 1e-9, math.abs(at.z + reach) < 1e-9 }).toEqual({
				true,
				true,
			})
			expect(math.abs(away.x * reach - away.z * -side * reach) < 1e-9).toBe(true)
		end
	end)

	it("lands inside the bounds", function()
		local edge = LooseRules.escape({ x = 99, z = 0 }, { x = 1, z = 0 }, 1, BOX)
		expect(edge.x).toBe(100)
	end)

	it("never crosses the way of who lost it while they walk on", function()
		local rng = Random.new(3)
		for index = 1, 100 do
			local side = if index % 2 == 0 then 1 else -1
			local at, away = LooseRules.escape({ x = 0, z = 0 }, { x = 0, z = -1 }, side, BIG)
			local ran = LooseRules.run(at, LooseRules.heading(rng, away), 9, BIG)
			expect(ran.x * side >= at.x * side - 1e-6).toBe(true)
		end
	end)

	it("gives every creature the time to get up before it runs", function()
		for name, creature in Creatures do
			local awake = creature.Clips.Awake
			expect({ name, awake ~= nil and awake.Seconds <= Trip.LooseRiseSeconds }).toEqual({
				name,
				true,
			})
		end
	end)
end)

-- How the server moves a loose beast: this long at a time, for as long as one lasts.
local CHECK_SECONDS = 0.2
local RUN_CHECKS = 45

local function isInside(point: WorldLayout.Point, rocks: { WorldLayout.Zone }): boolean
	for _, rock in rocks do
		if WorldLayout.inRectangle(point, rock.center, rock.size) then
			return true
		end
	end
	return false
end

-- Where whoever ran into `rock` stands, a stud from the middle of the side they came from.
local function atFace(rock: WorldLayout.Zone, facing: WorldLayout.Point): WorldLayout.Point
	return {
		x = rock.center.x - facing.x * (rock.size.x / 2 + 1),
		z = rock.center.z - facing.z * (rock.size.z / 2 + 1),
	}
end

-- Whether a beast that runs from `at` along `heading` is ever in one of `rocks`.
local function runsIntoRock(
	at: WorldLayout.Point,
	heading: WorldLayout.Point,
	ground: LooseRules.Ground,
	rocks: { WorldLayout.Zone }
): boolean
	for _ = 1, RUN_CHECKS do
		at, heading = LooseRules.run(at, heading, CHECK_SECONDS, ground)
		if isInside(at, rocks) then
			return true
		end
	end
	return false
end

describe("LooseRules beside a rock", function()
	-- 12 studs of rock right ahead of who stands at 0 and faces -z, with the room of a beast.
	local WALL: LooseRules.Ground = {
		bounds = BIG.bounds,
		outside = {},
		rocks = { { center = { x = 0, z = -7 }, size = { x = 17, z = 12 } } },
	}

	it("lands beside or behind who lost it when the ground ahead of them is a rock", function()
		for _, side in { 1, -1 } do
			local at, away = LooseRules.escape({ x = 0, z = 0 }, { x = 0, z = -1 }, side, WALL)
			expect(isInside(at, WALL.rocks)).toBe(false)
			expect({ at.x * side > 3, at.z > -0.01 }).toEqual({ true, true })
			expect(away.x * side > 0).toBe(true)
			expect(math.sqrt(at.x ^ 2 + at.z ^ 2)).toBeCloseTo(Trip.LooseDropStuds, 5)
		end
	end)

	it("never lands in what is solid of the plaza, nor runs through it", function()
		local ground = LooseRules.ground(1)
		local plot, inside = WorldLayout.plot(4), 0
		local solids = LandmarkRules.solids(nil, Landmarks, MapPieces)
		for seed = 1, 40 do
			local rng = Random.new(seed)
			local from =
				{ x = rng:NextNumber(-150, 150), z = rng:NextNumber(-55, plot.delivery.center.z) }
			-- Not against one: a beast that starts wedged runs straight on until it is clear.
			if not ZoneRules.isClear(from, ground.rocks) then
				continue
			end
			local at, heading = LooseRules.escape(from, LooseRules.heading(rng), 1, ground)
			for _ = 1, 40 do
				at, heading = LooseRules.run(at, heading, 0.25, ground)
				inside += if ZoneRules.isClear(at, solids) then 0 else 1
			end
		end
		expect(inside).toBe(0)
	end)

	it("bounces off a rock in its way", function()
		local at, heading = LooseRules.run({ x = 0, z = 0 }, { x = 0.6, z = -0.8 }, 0.2, WALL)

		expect(isInside(at, WALL.rocks)).toBe(false)
		expect(heading).toEqual({ x = 0.6, z = 0.8 })
		expect(at.x).toBeCloseTo(1.2, 5)
	end)
end)

describe("LooseRules in Canyon", function()
	it("never lands in a rock of Canyon nor runs through one", function()
		local landed, ran = 0, 0
		for seed = 1, 20 do
			local rng, ground = Random.new(seed), LooseRules.ground(seed)
			local rocks = SpawnRules.rocks(seed, "Canyon")
			for index = 0, 4 * #rocks - 1 do
				local angle = index * math.pi / 2
				local facing = { x = math.round(math.cos(angle)), z = math.round(math.sin(angle)) }
				local from = atFace(rocks[1 + index // 4], facing)
				-- Nobody stands where two rocks meet.
				if isInside(from, rocks) then
					continue
				end
				local side = if index % 8 < 4 then 1 else -1
				local at, away = LooseRules.escape(from, facing, side, ground)
				expect(isInside(at, rocks)).toBe(false)
				landed += 1
				-- Between rocks too close for its body, it leaves as it can.
				if not isInside(at, ground.rocks) then
					ran += 1
					local heading = LooseRules.heading(rng, away)
					expect(runsIntoRock(at, heading, ground, rocks)).toBe(false)
				end
			end
		end
		expect(ran > 0.95 * landed and landed > 500).toBe(true)
	end)
end)

describe("LooseRules with a Large beast in Canyon", function()
	-- From the middle of the body of a Large beast to its corner: 3 by 4 studs, grown by its size.
	local CORNER = math.sqrt(3 ^ 2 + 4 ^ 2) / 2 * SizeRules.scale("Large")

	it("keeps its corners out of the rocks, and almost always finds where to land", function()
		local landed, stayed, corners = 0, 0, 0
		for seed = 1, 20 do
			local ground = LooseRules.ground(seed)
			local rocks = SpawnRules.rocks(seed, "Canyon")
			local reach = ZoneRules.grown(rocks, CORNER)
			for index = 0, 4 * #rocks - 1 do
				local angle = index * math.pi / 2
				local facing = { x = math.round(math.cos(angle)), z = math.round(math.sin(angle)) }
				local from = atFace(rocks[1 + index // 4], facing)
				if isInside(from, rocks) then
					continue
				end
				local at = LooseRules.escape(from, facing, 1, ground)
				landed += 1
				if at == from then
					stayed += 1
				elseif isInside(at, reach) then
					corners += 1
				end
			end
		end
		expect(corners).toBe(0)
		expect(landed > 500 and stayed < 0.02 * landed).toBe(true)
	end)
end)

describe("LooseRules with no way out", function()
	it("stays where it was lost and heads back when the ground all around is rock", function()
		local ground: LooseRules.Ground = {
			bounds = BIG.bounds,
			outside = {},
			rocks = { { center = { x = 0, z = 0 }, size = { x = 60, z = 60 } } },
		}

		local at, away = LooseRules.escape({ x = 1, z = 2 }, { x = 0, z = -1 }, 1, ground)

		expect(at).toEqual({ x = 1, z = 2 })
		expect({ away.x == 0, away.z }).toEqual({ true, 1 })
	end)

	it("turns on the spot in a gap it cannot leave, and enters no rock", function()
		-- A gap of 2 by 2 studs, closed by a rock on each side.
		local ground: LooseRules.Ground = {
			bounds = BIG.bounds,
			outside = {},
			rocks = {
				{ center = { x = 11, z = 0 }, size = { x = 20, z = 60 } },
				{ center = { x = -11, z = 0 }, size = { x = 20, z = 60 } },
				{ center = { x = 0, z = 11 }, size = { x = 60, z = 20 } },
				{ center = { x = 0, z = -11 }, size = { x = 60, z = 20 } },
			},
		}

		local at, heading = LooseRules.run({ x = 0, z = 0 }, { x = 0.6, z = -0.8 }, 0.2, ground)

		expect(at).toEqual({ x = 0, z = 0 })
		expect(heading).toEqual({ x = -0.6, z = 0.8 })
		expect(runsIntoRock(at, heading, ground, ground.rocks)).toBe(false)
	end)
end)
