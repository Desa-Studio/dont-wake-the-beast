--!strict
-- Tests for GuardRules: who wakes the mother of a beast up, how fast she runs behind who took it, which
-- way, and what a player who walks and one who sprints get (spec 009, L).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Guards)
local Movement = require(ReplicatedStorage.Shared.Config.Movement)
local Trip = require(ReplicatedStorage.Shared.Config.Trip)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local GuardRules = require(ReplicatedStorage.Shared.Rules.GuardRules)
local MovementRules = require(ReplicatedStorage.Shared.Rules.MovementRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ZoneRules = require(ReplicatedStorage.Shared.Rules.ZoneRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local TICK = Config.CheckSeconds
-- The Speed of somebody who has just done the tutorial, and a beast of Meadow they can take.
local NOVICE = 150
local RARE = BeastRegistry.get("meadow_rare")

local function walkingPace(speed: number, sprinting: boolean): number
	return Movement.BaseWalkSpeed
		* MovementRules.walkFactor({
			speed = speed,
			weight = RARE.weight,
			sprinting = sprinting,
			restless = false,
		})
end

-- The first Speed that has an easy way home with `species` from `along` of its strip, a bite included.
local function easySpeed(species: Beast.Species, along: number): number
	local strip = WorldLayout.biome(species.biome)
	local way = {
		speed = 0,
		sleep = Trip.SleepMax,
		weight = species.weight,
		drain = species.sleepDrain,
		distance = strip.start + strip.length * along,
	}
	while not GuardRules.hasRoom(way) do
		way.speed += 100
	end
	return way.speed
end

-- Takes `species` home from `along` of its strip with `speed`, walking or, when `runs`, sprinting from when
-- she is on their heels until she is not, and returns how many times she caught them.
local function wayHome(species: Beast.Species, speed: number, along: number, runs: boolean): number
	local function paceOf(sprinting: boolean): number
		local weight = species.weight
		return Movement.BaseWalkSpeed
			* MovementRules.walkFactor({
				speed = speed,
				weight = weight,
				sprinting = sprinting,
				restless = false,
			})
	end
	local strip = WorldLayout.biome(species.biome)
	local z = -(strip.start + strip.length * along)
	local guard = GuardRules.wake({ x = 0, z = z }, species.biome, 0, paceOf(false))
	local now, bites, sprinting = 0, 0, false
	while guard.state ~= "Leave" and now < 60 do
		now += TICK
		local gap = z - guard.at.z
		sprinting = runs and guard.state == "Run" and gap < (if sprinting then 20 else 12)
		z += paceOf(sprinting) * TICK
		local pace = GuardRules.speedFor(speed, species.weight)
		if GuardRules.step(guard, { x = 0, z = z }, pace, now, TICK) == "bite" then
			bites += 1
		end
	end
	return bites
end

describe("GuardRules.wakes", function()
	it("wakes for a Rare or better, and lets the others go", function()
		expect(GuardRules.wakes("Common")).toBe(false)
		expect(GuardRules.wakes("Uncommon")).toBe(false)
		expect(GuardRules.wakes("Rare")).toBe(true)
		expect(GuardRules.wakes("Epic")).toBe(true)
		expect(GuardRules.wakes("Legendary")).toBe(true)
	end)
end)

describe("GuardRules.hasRoom", function()
	it("wants a way home that a bite leaves easy", function()
		local function room(speed: number, distance: number, sleep: number?): boolean
			return GuardRules.hasRoom({
				speed = speed,
				sleep = sleep or Trip.SleepMax,
				weight = RARE.weight,
				drain = RARE.sleepDrain,
				distance = distance,
			})
		end
		expect(room(NOVICE, 330)).toBe(false)
		expect(room(NOVICE, 100)).toBe(true)
		expect(room(1000, 330)).toBe(true)
		-- One that somebody left half awake.
		expect(room(1000, 330, Trip.LooseSleep)).toBe(false)
		expect(room(20000, 60, Trip.LooseSleep)).toBe(true)
	end)
end)

describe("GuardRules.speedFor", function()
	it(
		"is faster than who walks with the load and slower than who sprints, at any Speed",
		function()
			for _, speed in { 0, NOVICE, 2000, 8000, 20000, 200000 } do
				local pace = GuardRules.speedFor(speed, RARE.weight)
				expect(pace > walkingPace(speed, false)).toBe(true)
				expect(pace < walkingPace(speed, true)).toBe(true)
				expect(pace - walkingPace(speed, false) <= Config.CloseStuds).toBe(true)
			end
		end
	)
end)

describe("GuardRules.wake", function()
	it("gets up behind the player, on the side away from the plaza", function()
		local guard = GuardRules.wake({ x = 10, z = -300 }, "Meadow", 5, 16)

		expect(guard.at).toEqual({ x = 10, z = -300 - Config.StartStuds })
		expect(guard.state).toBe("Rise")
	end)

	it("gets up sooner behind who goes fast, but never before they saw her", function()
		local slow = GuardRules.wake({ x = 0, z = -300 }, "Meadow", 5, 10)
		local fast = GuardRules.wake({ x = 0, z = -300 }, "Meadow", 5, 20)
		local fastest = GuardRules.wake({ x = 0, z = -300 }, "Meadow", 5, 48)

		expect(slow.stateEndsAt).toBeCloseTo(5 + Config.RiseSeconds)
		expect(fast.stateEndsAt < slow.stateEndsAt).toBe(true)
		expect(fastest.stateEndsAt).toBeCloseTo(5 + Config.LeastRiseSeconds)
	end)

	it(
		"lasts to the gate of her biome in the first one, and one biome more in the others",
		function()
			local meadow, swamp = WorldLayout.biome("Meadow"), WorldLayout.biome("Swamp")
			local inSwamp = { x = 0, z = -(swamp.start + 200) }
			expect(GuardRules.wake({ x = 0, z = -300 }, "Meadow", 0, 16).gate).toBe(meadow.start)
			expect(GuardRules.wake(inSwamp, "Swamp", 0, 16).gate).toBe(meadow.start)
		end
	)

	it("stays inside the strip at its far end, beside the player instead", function()
		local strip = WorldLayout.biome("Meadow")
		local far = -(strip.start + strip.length)
		local guard = GuardRules.wake({ x = 10, z = far + 8 }, "Meadow", 0, 16)

		expect(guard.at.z >= far).toBe(true)
		expect(guard.at.x < 10).toBe(true)
		expect(math.abs(guard.at.x) <= strip.width / 2).toBe(true)
	end)
end)

describe("GuardRules.wake among what is solid", function()
	local PLAYER = { x = 10, z = -300 }

	local function wakeIn(solids: { WorldLayout.Zone }): WorldLayout.Point
		return GuardRules.wake(PLAYER, "Meadow", 0, 16, false, solids).at
	end

	it("gets up beside a rock and not in it, as far behind the player as ever", function()
		local rock = { center = { x = 10, z = -320 }, size = { x = 10, z = 10 } }
		local at = wakeIn({ rock })

		expect(ZoneRules.isClear(at, ZoneRules.grown({ rock }, Config.RoomStuds))).toBe(true)
		local x, z = at.x - PLAYER.x, at.z - PLAYER.z
		expect(math.sqrt(x * x + z * z)).toBeCloseTo(Config.StartStuds, 4)
		expect(z < 0).toBe(true)
	end)

	it("has nothing between her and the player", function()
		local wall = { center = { x = 10, z = -308 }, size = { x = 12, z = 2 } }
		local at = wakeIn({ wall })
		expect(#ZoneRules.entered(at, PLAYER, { wall })).toBe(0)
	end)

	it("finds another place for who stands at the very end of the strip", function()
		local strip = WorldLayout.biome("Meadow")
		local player = { x = 10, z = -(strip.start + strip.length) + 1 }
		local rock = { center = { x = -9, z = player.z }, size = { x = 10, z = 10 } }
		local at = GuardRules.wake(player, "Meadow", 0, 16, false, { rock }).at
		expect(ZoneRules.isClear(at, { rock })).toBe(true)
	end)

	it("gets up where she always does with no better place", function()
		local all = { center = PLAYER, size = { x = 200, z = 200 } }
		expect(wakeIn({ all })).toEqual({ x = 10, z = -300 - Config.StartStuds })
	end)
end)

describe("GuardRules.step", function()
	it("does not move until she is up", function()
		local guard = GuardRules.wake({ x = 0, z = -300 }, "Meadow", 0, 16)
		GuardRules.step(guard, { x = 0, z = -290 }, 20, Config.RiseSeconds - 0.1, TICK)
		expect(guard.at.z).toBe(-300 - Config.StartStuds)

		GuardRules.step(guard, { x = 0, z = -290 }, 20, Config.RiseSeconds, TICK)
		GuardRules.step(guard, { x = 0, z = -290 }, 20, Config.RiseSeconds + TICK, TICK)
		expect(guard.state).toBe("Run")
		-- Far behind she rushes.
		expect(guard.at.z).toBeCloseTo(-300 - Config.StartStuds + 20 * Config.RushTimes * TICK)
	end)

	it("rushes until she is near, and then goes at her pace", function()
		local guard = GuardRules.wake({ x = 0, z = -300 }, "Meadow", 0, 16)
		guard.at, guard.state = { x = 0, z = -300 - Config.NearStuds + 1 }, "Run"
		GuardRules.step(guard, { x = 0, z = -300 }, 20, 2, TICK)
		local before = guard.at.z
		-- They get away: she does not rush again.
		GuardRules.step(guard, { x = 0, z = -260 }, 20, 2.1, TICK)
		expect(guard.at.z - before).toBeCloseTo(20 * TICK)
	end)

	it("goes the way the player went, round what they went round", function()
		local guard = GuardRules.wake({ x = 0, z = -300 }, "Meadow", 0, 16)
		local now, widest = 0, 0
		-- To the side, along and back: straight at them she would cut the corner.
		local x, z = 0, -300
		while guard.state ~= "Sit" and now < 30 do
			now += TICK
			if x < 40 then
				x += 2
			elseif z < -240 then
				z += 2
			end
			GuardRules.step(guard, { x = x, z = z }, 16, now, TICK)
			if guard.at.z < -298 then
				widest = math.max(widest, guard.at.x)
			end
		end
		expect(guard.state).toBe("Sit")
		expect(widest > 35).toBe(true)
	end)
end)

describe("GuardRules of the first one", function()
	-- The seconds from when the first mother of a player runs until she catches who only walks.
	local function reached(gentle: boolean): number
		local guard = GuardRules.wake({ x = 0, z = -300 }, "Meadow", 0, 16, gentle)
		local z, now = -300, 0
		local pace = GuardRules.speedFor(500, RARE.weight, gentle)
		while guard.bites == 0 and now < 28 do
			now += TICK
			z += walkingPace(500, false) * TICK
			GuardRules.step(guard, { x = 0, z = z }, pace, now, TICK)
		end
		return now
	end

	it("comes slower than the others, and has enough after one", function()
		expect(reached(true) > reached(false) + 2).toBe(true)
		local guard = GuardRules.wake({ x = 0, z = -300 }, "Meadow", 0, 16, true)
		local now, bites = 0, 0
		while guard.state ~= "Leave" and now < 60 do
			now += TICK
			if GuardRules.step(guard, { x = 0, z = -300 }, 16, now, TICK) == "bite" then
				bites += 1
			end
		end
		expect(bites).toBe(1)
	end)

	it("only comes in the first biome, and always; the next ones, as chance says", function()
		expect(GuardRules.comes("Meadow", false, 0.99)).toBe(true)
		expect(GuardRules.comes("Volcano", false, 0)).toBe(false)
		expect(GuardRules.comes("Volcano", true, Config.Chance - 0.01)).toBe(true)
		expect(GuardRules.comes("Meadow", true, Config.Chance + 0.01)).toBe(false)
	end)
end)

describe("GuardRules.hold", function()
	it("stops her time: who waits does not tire her", function()
		local guard = GuardRules.wake({ x = 0, z = -300 }, "Meadow", 0, 16)
		local up, tired = guard.stateEndsAt, guard.tiredAt
		GuardRules.hold(guard, 5)
		expect(guard.stateEndsAt).toBe(up + 5)
		expect(guard.tiredAt).toBe(tired + 5)
	end)
end)

describe("GuardRules when she has enough", function()
	it("sits down after a bite, goes on, and has enough after the last one", function()
		local guard = GuardRules.wake({ x = 0, z = -300 }, "Meadow", 0, 16)
		local still, now, bites = { x = 0, z = -300 }, 0, {}
		while guard.state ~= "Leave" and now < 60 do
			now += TICK
			if GuardRules.step(guard, still, 16, now, TICK) == "bite" then
				table.insert(bites, now)
			end
		end
		expect(#bites).toBe(Config.MostBites)
		expect(bites[2] - bites[1] >= Config.SitSeconds).toBe(true)
	end)

	it("lets go of who leaves her biome and of who holds out", function()
		local guard = GuardRules.wake({ x = 0, z = -300 }, "Meadow", 0, 16)
		GuardRules.step(guard, { x = 0, z = -61 }, 16, 1, TICK)
		expect(guard.state).toBe("Rise")
		GuardRules.step(guard, { x = 0, z = -59 }, 16, 1.1, TICK)
		expect(guard.state).toBe("Leave")

		local tired = GuardRules.wake({ x = 0, z = -300 }, "Meadow", 0, 16)
		GuardRules.step(tired, { x = 0, z = -100 }, 1, Config.TiredSeconds, TICK)
		expect(tired.state).toBe("Leave")
	end)
end)

describe("GuardRules on the way home", function()
	it("catches who only walks and never who sprints in time, in every biome", function()
		for _, biome in WorldLayout.biomes() do
			local species = BeastRegistry.get(string.lower(biome) .. "_rare")
			for _, along in { 0.6, 0.7, 0.8 } do
				local speed = easySpeed(species, along)
				for _, times in { 1, 2 } do
					local walking = wayHome(species, speed * times, along, false)
					expect(walking >= 1 and walking <= Config.MostBites).toBe(true)
					expect(wayHome(species, speed * times, along, true)).toBe(0)
				end
			end
		end
	end)
end)

-- How many times she catches who sprints all the way from `along` of `biome`, with checks as uneven as those
-- of a server: from CheckSeconds to a frame more, the first of them `first` of that way.
local function sprint(biome: string, speed: number, along: number, first: number): number
	local strip = WorldLayout.biome(biome)
	local z = -(strip.start + strip.length * along)
	local guard = GuardRules.wake({ x = 0, z = z }, biome, 0, walkingPace(speed, false))
	local now, bites, turn = 0, 0, first
	while guard.state ~= "Leave" do
		turn = (turn + 0.37) % 1
		local seconds = TICK + turn / 60
		now += seconds
		z += walkingPace(speed, true) * seconds
		local pace = GuardRules.speedFor(speed, RARE.weight)
		if GuardRules.step(guard, { x = 0, z = z }, pace, now, seconds) == "bite" then
			bites += 1
		end
	end
	return bites
end

describe("GuardRules after who never stops sprinting", function()
	it("never catches them, at any Speed", function()
		for _, biome in WorldLayout.biomes() do
			for _, speed in { 1000, 9000, 40000, 100000, 250000, 1000000 } do
				for first = 0, 0.95, 0.05 do
					expect(sprint(biome, speed, 0.7, first)).toBe(0)
				end
			end
		end
	end)

	it("does not catch in one leap who is not near yet, however late the check", function()
		local guard = GuardRules.wake({ x = 0, z = -300 }, "Meadow", 0, 16)
		guard.state = "Run"
		local player = { x = 0, z = guard.at.z + Config.NearStuds + 1 }
		expect(GuardRules.step(guard, player, 48, 2, 0.5)).toBeNil()
		expect(player.z - guard.at.z).toBeCloseTo(Config.NearStuds, 4)
	end)
end)

describe("GuardRules of who gets away clean", function()
	it("praises who she ran after for a while and never caught", function()
		local guard = GuardRules.wake({ x = 0, z = -300 }, "Meadow", 0, 16)
		expect(GuardRules.isClean(guard)).toBe(false)
		guard.state = "Run"
		local now, z = 2, -300
		while now < 2 + Config.CleanSeconds + 0.05 do
			now, z = now + TICK, z + 3
			GuardRules.step(guard, { x = 0, z = z }, 16, now, TICK)
		end
		expect(GuardRules.isClean(guard)).toBe(true)
		guard.bites = 1
		expect(GuardRules.isClean(guard)).toBe(false)
	end)

	it("pays what that beast makes in a few seconds", function()
		local entry = { species = RARE.id }
		expect(GuardRules.coins(entry)).toBe(
			math.floor(EconomyRules.beastRate(entry) * Config.CleanCoinSeconds)
		)
	end)
end)
