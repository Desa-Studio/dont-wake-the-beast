--!strict
-- Tests for the mud of Swamp (decision D80): a pool takes 40 % of the speed of whoever stands in
-- it, carrying or not, gives it back once they leave, and takes nothing from a Sleep bar. The
-- server draws each pool on the ground of its strip.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local MovementConfig = require(ReplicatedStorage.Shared.Config.Movement)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local MovementRules = require(ReplicatedStorage.Shared.Rules.MovementRules)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local Parts = require(ServerScriptService.Server.Services.World.Parts)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local USER_ID = 8000000001
-- Light enough that a new player who carries it walks well above MinFactor / 0.6, so that the
-- mud shows on top of the weight instead of meeting the floor of the factor.
local SPECIES = "meadow_common"
local HEIGHT = 3
-- WalkSpeed and a part's size are 32-bit floats.
local DIGITS = 4
-- In Meadow, which has no mud, far from every plot and pothole.
local DRY = Vector3.new(0, HEIGHT, -300)
-- A step a little longer than CheckSeconds, so that it always runs one check of Movement.
local CYCLE_SECONDS = MovementConfig.CheckSeconds * 1.25
-- More frames than the map needs, while every look at the clock costs a millisecond.
local FRAMES_TO_FINISH = 1000
local SEED = 7

local h: ServerHarness.Harness
local bumps: { TripTypes.Hazard }

-- The middle of the first mud pool of Swamp for the harness's seed.
local function inPool(): Vector3
	local pool = SpawnRules.mud(h.seed or 1, "Swamp")[1]
	return Vector3.new(pool.center.x, HEIGHT, pool.center.z)
end

local function walkSpeedOf(player: Player): number
	local character = assert(player.Character, "expected a character")
	return assert(character:FindFirstChildOfClass("Humanoid"), "expected a Humanoid").WalkSpeed
end

local function cycle()
	ServerHarness.step(h, CYCLE_SECONDS)
end

-- A player with Swamp open who captures a beast at `at` and stands there.
local function carryAt(at: Vector3): (Player, Session)
	local player, session = ServerHarness.enter(h, USER_ID, at)
	h.ctx.Biomes.open(session, "Swamp")
	local beastId = h.ctx.Beasts.spawn(SPECIES, at)
	expect(ServerHarness.act(h, session, "CaptureStart", { beastId = beastId }).ok).toBe(true)
	h.clock:advance(TripConfig.CaptureHoldSeconds)
	expect(ServerHarness.act(h, session, "CaptureFinish", { beastId = beastId }).ok).toBe(true)
	return player, session
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	h = ServerHarness.boot()
	bumps = {}
	h.ctx.Hazards.Bumped:Connect(function(_session: Session, hazard: TripTypes.Hazard)
		table.insert(bumps, hazard)
	end)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- Boots World alone with a root for its map, for SEED, and lets it build the whole map.
local function buildMap(): Instance
	ServerHarness.destroy(h)
	jest.resetModules()
	h = ServerHarness.boot({
		modules = { "PlayerSession", "PlayerStateSync", "World" },
		world = true,
		seed = SEED,
	})
	local now = 0
	jest.spyOn(h.clock, "now").mockImplementation(function(): number
		now += 0.001
		return now
	end)
	for _ = 1, FRAMES_TO_FINISH do
		h.frame:Fire(1 / 60)
	end
	return assert(h.root:FindFirstChild("World"), "expected the map under the root")
end

-- The slab of `slabs` centred on `pool`.
local function slabAt(slabs: { BasePart }, pool: WorldLayout.Zone): BasePart
	for _, slab in slabs do
		local offset = Vector3.new(pool.center.x, slab.Position.Y, pool.center.z) - slab.Position
		if offset.Magnitude < 0.01 then
			return slab
		end
	end
	error(`expected a slab of mud at {pool.center.x}, {pool.center.z}`)
end

-- The parts named Mud under `strip`.
local function mudOf(strip: Instance): { BasePart }
	local found = {}
	for _, item in strip:GetDescendants() do
		if item:IsA("BasePart") and item.Name == "Mud" then
			table.insert(found, item)
		end
	end
	return found
end

describe("Mud without cargo", function()
	it("slows a player without cargo in a Swamp pool", function()
		local player = ServerHarness.enter(h, USER_ID, DRY)
		cycle()
		local dry = walkSpeedOf(player)

		ServerHarness.moveTo(h, player, inPool())
		cycle()

		expect(dry).toBe(MovementConfig.BaseWalkSpeed)
		expect(walkSpeedOf(player)).toBeCloseTo(dry * (1 - TripConfig.MudSlow), DIGITS)
	end)

	it("restores the pace when the player leaves the pool", function()
		local player = ServerHarness.enter(h, USER_ID, inPool())
		cycle()
		local muddy = walkSpeedOf(player)

		ServerHarness.moveTo(h, player, DRY)
		cycle()

		expect(muddy < MovementConfig.BaseWalkSpeed).toBe(true)
		expect(walkSpeedOf(player)).toBe(MovementConfig.BaseWalkSpeed)
	end)
end)

describe("Mud with cargo", function()
	it("slows a player with cargo in a pool on top of the weight", function()
		local player, session = carryAt(inPool())
		cycle()

		local load = h.ctx.Trip.loadOf(session)
		local factor = MovementRules.walkFactor({
			speed = 0,
			weight = load.weight,
			sprinting = false,
			restless = load.restless,
		})
		expect(load.weight > 0).toBe(true)
		expect(factor * (1 - TripConfig.MudSlow) > MovementConfig.MinFactor).toBe(true)
		expect(walkSpeedOf(player)).toBeCloseTo(
			MovementConfig.BaseWalkSpeed * factor * (1 - TripConfig.MudSlow),
			DIGITS
		)
	end)

	it("takes no Sleep in the mud", function()
		local _, session = carryAt(inPool())
		local start = h.clock:now()
		local bar = h.ctx.Trip.metersOf(session)[1]
		local before = SleepRules.meterAt(bar, start)

		ServerHarness.run(h, 3)

		expect(h.ctx.Hazards.inMud(session)).toBe(true)
		local after = SleepRules.meterAt(h.ctx.Trip.metersOf(session)[1], h.clock:now())
		expect(after).toBeCloseTo(before - bar.rate * (h.clock:now() - start), 10)
		expect(bumps).toEqual({})
	end)
end)

describe("Mud on the map", function()
	it("draws every Swamp pool as a slab of mud on the ground that nothing bumps into", function()
		local map = buildMap()
		local swamp = assert(map:FindFirstChild("Swamp"), "expected Swamp")
		local meadow = assert(map:FindFirstChild("Meadow"), "expected Meadow")
		local slabs = mudOf(swamp)
		local pools = SpawnRules.mud(SEED, "Swamp")

		expect(#mudOf(meadow)).toBe(0)
		expect(#slabs).toBe(#pools)
		for _, pool in pools do
			local slab = slabAt(slabs, pool)
			expect(slab.Material).toBe(Enum.Material.Mud)
			-- A part's size is a 32-bit float: a pool cut by a side has a fraction.
			expect(slab.Size.X).toBeCloseTo(pool.size.x, DIGITS)
			expect(slab.Size.Z).toBeCloseTo(pool.size.z, DIGITS)
			expect({ slab.Anchored, slab.CanCollide, slab.CanTouch, slab.CanQuery }).toEqual({
				true,
				false,
				false,
				false,
			})
			-- On the ground (its top at 0), and under the top of a pothole mark it may overlap.
			local top = slab.Position.Y + slab.Size.Y / 2
			expect(top > 0 and top < Parts.MARK_THICKNESS).toBe(true)
		end
	end)
end)
