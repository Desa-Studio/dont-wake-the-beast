--!strict
-- Tests for GiantRules: when a giant wakes up, which one, who gets to it, how much calm it takes and what
-- it pays (spec 007, G1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Giant)
local GiantRules = require(ReplicatedStorage.Shared.Rules.GiantRules)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Giant = require(ReplicatedStorage.Shared.Types.Giant)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- A real server time, 2026-12-24 at a whole half hour, and the turn whose night starts then.
local START = 1798128000
local TURN = START / 1800

local EVERYWHERE = { "Meadow", "Swamp", "Canyon", "Frost", "Volcano" }
local FAST = 48

-- When the giant of `turn` begins to stir: 120 s after the dawn of its night.
local function stirsAt(turn: number): number
	return NightRules.at(turn * 1800).endsAt + 120
end

describe("GiantRules.at", function()
	it("begins 120 s after the dawn of every sixth night", function()
		for turn = TURN, TURN + 20 do
			local moment = GiantRules.at(turn * 1800)
			expect(moment.turn).toBe(turn)
			expect(moment.stirsAt).toBe(stirsAt(turn))
		end
	end)

	it("goes through its phases at their seconds", function()
		local start, phases = stirsAt(TURN), {}
		for _, second in { -1, 0, 14, 15, 74, 75, 89, 90 } do
			table.insert(phases, GiantRules.at(start + second).phase)
		end
		expect(phases).toEqual({
			"Asleep",
			"Stirring",
			"Stirring",
			"Waking",
			"Waking",
			"Ending",
			"Ending",
			"Asleep",
		})
	end)

	it("looks at the next one once its ending is over", function()
		expect(GiantRules.at(stirsAt(TURN) + 89).turn).toBe(TURN)
		expect(GiantRules.at(stirsAt(TURN) + 90).turn).toBe(TURN + 1)
	end)

	it("never lasts into the warning of the next night", function()
		for turn = TURN, TURN + 40 do
			for second = 0, 89 do
				expect(NightRules.at(stirsAt(turn) + second).phase).toBe("Day")
			end
		end
	end)
end)

describe("GiantRules.pick", function()
	local newcomer = { biomes = { "Meadow" }, walkSpeed = 16 }

	it("takes turns between the Tortoise and the Bull for a server with a newcomer", function()
		local veteran = { biomes = EVERYWHERE, walkSpeed = FAST }
		local seen = {}
		for turn = 0, 3 do
			table.insert(seen, GiantRules.pick(turn, { veteran, newcomer }))
		end
		expect(seen).toEqual({ "Tortoise", "Bull", "Tortoise", "Bull" })
	end)

	it("goes round all six when everybody has every biome open and walks fast", function()
		local seen = {}
		for turn = 0, 6 do
			table.insert(seen, GiantRules.pick(turn, { { biomes = EVERYWHERE, walkSpeed = FAST } }))
		end
		expect(seen).toEqual({
			"Tortoise",
			"Bull",
			"Crocodile",
			"Dragon",
			"PolarBear",
			"Salamander",
			"Tortoise",
		})
	end)

	it("leaves out the ones that somebody just reborn cannot walk to in time", function()
		local reborn = { biomes = EVERYWHERE, walkSpeed = 16 }
		local seen: { [string]: boolean } = {}
		for turn = 0, 11 do
			seen[GiantRules.pick(turn, { reborn })] = true
		end
		expect(seen.Tortoise and seen.Bull).toBe(true)
		expect(seen.PolarBear).toBeNil()
		expect(seen.Salamander).toBeNil()
	end)
end)

describe("GiantRules.isWorthGoing", function()
	-- One for a single player, who needs 25 s of calm, that wakes up at 15 and sneezes at 75.
	local function view(goal: number, value: number, rate: number): Giant.GiantView
		return {
			name = "Bull",
			stirsAt = 0,
			wakesAt = 15,
			endsAt = 75,
			goal = goal,
			bar = { value = value, at = 15, rate = rate },
			calming = false,
			helped = 0,
		}
	end

	it("sends who gets there with time to calm it, and nobody one second later", function()
		expect(GiantRules.isWorthGoing(view(25, 0, 0), 0, 50)).toBe(true)
		expect(GiantRules.isWorthGoing(view(25, 0, 0), 0, 51)).toBe(false)
		expect(GiantRules.isWorthGoing(view(25, 0, 0), 40, 10)).toBe(true)
		expect(GiantRules.isWorthGoing(view(25, 0, 0), 41, 10)).toBe(false)
	end)

	it("counts on the others of the server, and on the calm it has", function()
		expect(GiantRules.isWorthGoing(view(95, 0, 0), 0, 60)).toBe(true)
		expect(GiantRules.isWorthGoing(view(95, 0, 0), 0, 64)).toBe(false)
		expect(GiantRules.isWorthGoing(view(25, 15, 0), 50, 15)).toBe(true)
	end)

	it("sends nobody to one that is calm before they would be paid", function()
		expect(GiantRules.isWorthGoing(view(35, 0, 1), 15, 20)).toBe(true)
		expect(GiantRules.isWorthGoing(view(35, 0, 1), 15, 26)).toBe(false)
		expect(GiantRules.isWorthGoing(view(35, 0, 1), 15, 40)).toBe(false)
	end)
end)

describe("GiantRules.canCalm", function()
	it("takes who stands on a light and nobody one stud past it", function()
		for _, name in Config.Order do
			local spot = Config.Places[name].Spots[3]
			-- Towards the middle of the map, away from its head.
			local out = if name == "Tortoise"
				then Vector3.new(0, 0, -1)
				else Vector3.new(-math.sign(spot.X), 0, 0)
			local at = Vector3.new(spot.X, 3, spot.Y)
			expect({ name, GiantRules.canCalm(name, at) }).toEqual({ name, true })
			expect({ name, GiantRules.canCalm(name, at + out * (Config.SpotRadius + 1)) }).toEqual({
				name,
				false,
			})
		end
	end)

	it("takes who stands by its head, against the wall of the stage", function()
		expect(GiantRules.canCalm("Bull", Vector3.new(-98, 3, -290))).toBe(true)
		expect(GiantRules.canCalm("Crocodile", Vector3.new(98, 3, -620))).toBe(true)
		expect(GiantRules.canCalm("Bull", Vector3.new(98, 3, -290))).toBe(false)
	end)

	it("is false for a place that is not a number", function()
		expect(GiantRules.canCalm("Bull", Vector3.new(0 / 0, 3, -290))).toBe(false)
	end)
end)

describe("GiantRules.nearestSpot", function()
	it("is the light with the fewest studs to the player", function()
		local spots = Config.Places.Bull.Spots
		expect(GiantRules.nearestSpot("Bull", Vector3.new(0, 3, 0))).toBe(spots[1])
		expect(GiantRules.nearestSpot("Bull", Vector3.new(-60, 3, -400))).toBe(spots[6])
	end)
end)

describe("the lights of each giant", function()
	it("are six, inside the map and in its stage, and none touches another", function()
		for _, name in Config.Order do
			local place = Config.Places[name]
			expect({ name, #place.Spots }).toEqual({ name, 6 })
			for index, spot in place.Spots do
				local point = { x = spot.X, z = spot.Y }
				expect({ name, index, WorldLayout.isInside(point) }).toEqual({ name, index, true })
				if place.Biome then
					expect(WorldLayout.biomeAt(spot.Y)).toBe(place.Biome)
				end
				for other = index + 1, 6 do
					local apart = (place.Spots[other] - spot).Magnitude
					expect({ name, index, other, apart >= 2 * Config.SpotRadius }).toEqual({
						name,
						index,
						other,
						true,
					})
				end
			end
		end
	end)
end)

describe("GiantRules.goalFor", function()
	it("grows with the players there are", function()
		expect(GiantRules.goalFor(1)).toBe(25)
		expect(GiantRules.goalFor(2)).toBe(35)
		expect(GiantRules.goalFor(8)).toBe(95)
	end)

	it("lets one player alone calm it after 30 s on the way", function()
		expect(GiantRules.goalFor(1) <= Config.WakeSeconds - 30).toBe(true)
	end)

	it("lets three of eight calm it with 32 s each", function()
		expect(GiantRules.goalFor(8) <= 3 * 32).toBe(true)
	end)

	it("asks as much of an empty server as of one player", function()
		expect(GiantRules.goalFor(0)).toBe(25)
	end)
end)

describe("GiantRules.calmAt", function()
	it("rises one second of calm per second and helper", function()
		local bar = { value = 4, at = 100, rate = 3 }
		expect(GiantRules.calmAt(bar, 25, 100)).toBe(4)
		expect(GiantRules.calmAt(bar, 25, 102)).toBe(10)
	end)

	it("stays between 0 and the goal", function()
		local bar = { value = 4, at = 100, rate = 3 }
		expect(GiantRules.calmAt(bar, 25, 1000)).toBe(25)
		expect(GiantRules.calmAt(bar, 25, 90)).toBe(4)
	end)
end)

describe("the eye of the giant", function()
	-- One that wakes up at 1,000 with `value` seconds of calm out of 25 and nobody on it.
	local function viewWith(value: number, ending: ("Calmed" | "Sneezed")?, endedAt: number?)
		return {
			name = "Bull",
			stirsAt = 985,
			wakesAt = 1000,
			endsAt = 1060,
			goal = 25,
			bar = { value = value, at = 1000, rate = 0 },
			calming = false,
			helped = 0,
			ending = ending,
			endedAt = endedAt,
		}
	end

	it("is shut while it stirs and wide open when its time is up", function()
		expect(GiantRules.eyeOpen(viewWith(0), 990)).toBe(0)
		expect(GiantRules.eyeOpen(viewWith(0), 1000)).toBe(0)
		expect(GiantRules.eyeOpen(viewWith(0), 1060)).toBe(1)
	end)

	it("closes as it gets calm", function()
		local wild = GiantRules.eyeOpen(viewWith(0), 1030)
		local half = GiantRules.eyeOpen(viewWith(12.5), 1030)
		expect(half).toBeCloseTo(wild / 2)
		expect(GiantRules.eyeOpen(viewWith(25), 1030)).toBe(0)
	end)

	it("is shut soon after either ending", function()
		expect(GiantRules.eyeOpen(viewWith(5, "Sneezed", 1060), 1060) > 0.7).toBe(true)
		expect(GiantRules.eyeOpen(viewWith(5, "Sneezed", 1060), 1063)).toBe(0)
		expect(GiantRules.eyeOpen(viewWith(20, "Calmed", 1040), 1043)).toBe(0)
	end)

	it("says what it does at each instant", function()
		expect(GiantRules.stageOf(viewWith(0), 999)).toBe("Stirring")
		expect(GiantRules.stageOf(viewWith(0), 1000)).toBe("Waking")
		expect(GiantRules.stageOf(viewWith(25, "Calmed", 1040), 1041)).toBe("Ending")
	end)
end)

describe("GiantRules.reward", function()
	it("pays a minute and a half of the pen in whole coins, and 150 at least", function()
		expect(GiantRules.reward(10.55)).toBe(949)
		expect(GiantRules.reward(0)).toBe(150)
	end)
end)

describe("GiantRules.isPaid", function()
	it("needs five seconds of help", function()
		expect(GiantRules.isPaid(4.99)).toBe(false)
		expect(GiantRules.isPaid(5)).toBe(true)
	end)
end)
