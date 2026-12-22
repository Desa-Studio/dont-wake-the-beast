--!strict
-- Tests for the rocks of Canyon (decision D80): a player who carries a beast and walks into one
-- loses 12 of Sleep, once per second and rock, and the map has each one as a solid part.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local HazardSteps = require(ReplicatedStorage.Tests.server.Services.HazardSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session
type Zone = WorldLayout.Zone

local USER_ID = 8000000001
local SPECIES = "meadow_common"
local HEIGHT = 3
-- In Meadow, far from every plot and pothole: where the beast is captured.
local MEADOW = Vector3.new(0, HEIGHT, -300)
local SEED = 7
-- More frames than the map needs, while every look at the clock costs a millisecond.
local FRAMES_TO_FINISH = 2000

local h: ServerHarness.Harness
local bumps: { TripTypes.Hazard }

-- Whether `zones` has one within `reach` studs of (`x`, `z`), other than `except`.
local function isNear(zones: { Zone }, x: number, z: number, except: Zone?): boolean
	for _, zone in zones do
		local isSame = except
			and zone.center.x == except.center.x
			and zone.center.z == except.center.z
		if
			not isSame
			and math.abs(zone.center.x - x) <= zone.size.x / 2 + 4
			and math.abs(zone.center.z - z) <= zone.size.z / 2 + 4
		then
			return true
		end
	end
	return false
end

-- A spot `offset` studs towards the plaza from the counted edge of a rock of Canyon that has no
-- other rock and no pothole on that side; with `width`, of one at least that wide.
local function nearRock(offset: number, width: number?): Vector3
	local seed = h.seed or 1
	local rocks, potholes = SpawnRules.rocks(seed, "Canyon"), SpawnRules.potholes(seed, "Canyon")
	for _, rock in rocks do
		local edge = rock.center.z + rock.size.z / 2 + TripConfig.RockMargin
		if
			rock.size.x >= (width or 0)
			and not isNear(rocks, rock.center.x, edge, rock)
			and not isNear(potholes, rock.center.x, edge)
		then
			return Vector3.new(rock.center.x, HEIGHT, edge + offset)
		end
	end
	error("expected a rock of Canyon on its own")
end

-- A player with a beast in their arms, moved from Meadow to just out of the rock.
local function carryToRock(): (Player, Session)
	local player, session = HazardSteps.carry(h, USER_ID, MEADOW, SPECIES)
	h.ctx.Movement.teleport(session, CFrame.new(nearRock(0.3)))
	return player, session
end

-- The first bar of `session` now.
local function barOf(session: Session): number
	return SleepRules.meterAt(h.ctx.Trip.metersOf(session)[1], h.clock:now())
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

describe("Hazards rocks", function()
	it("takes 12 Sleep when the player walks into a rock", function()
		local player, session = carryToRock()
		local before = barOf(session)
		local rate = h.ctx.Trip.metersOf(session)[1].rate

		HazardSteps.walk(h, player, nearRock(0.3), nearRock(-0.3))

		expect(bumps).toEqual({ "rock" })
		local drained = rate * 2 * HazardSteps.FRAME_SECONDS
		expect(barOf(session)).toBeCloseTo(before - TripConfig.Bumps.rock - drained, 1)
	end)

	it("counts one rock once per second", function()
		local player = carryToRock()

		HazardSteps.walk(h, player, nearRock(0.3), nearRock(-0.3))
		HazardSteps.walk(h, player, nearRock(0.3), nearRock(-0.3))
		expect(bumps).toEqual({ "rock" })

		h.clock:advance(TripConfig.RockRepeatSeconds)
		HazardSteps.walk(h, player, nearRock(0.3), nearRock(-0.3))
		expect(bumps).toEqual({ "rock", "rock" })
	end)

	it("leaves a player without cargo alone", function()
		local player = ServerHarness.enter(h, USER_ID, nearRock(0.3))

		HazardSteps.walk(h, player, nearRock(0.3), nearRock(-0.3))

		expect(bumps).toEqual({})
	end)
end)

describe("Rocks and the beast that gets away", function()
	it("lets it land, get up and run in the open", function()
		-- Right against a rock so wide that both sides ahead are stone.
		local _, session = HazardSteps.carry(h, USER_ID, MEADOW, SPECIES)
		h.ctx.Movement.teleport(session, CFrame.new(nearRock(-0.5, 10)))
		local beastId = h.ctx.Trip.cargoOf(session)[1]
		ServerHarness.run(h, 100 / BeastRegistry.get(SPECIES).sleepDrain)
		ServerHarness.step(h, 0.25)
		expect(h.ctx.Trip.countOf(session)).toBe(0)

		local seen = 0
		for _ = 1, 40 do
			local beast = h.ctx.Beasts.get(beastId)
			if beast and beast.state == "Loose" then
				seen += 1
				for _, rock in SpawnRules.rocks(h.seed or 1, "Canyon") do
					local at = { x = beast.position.X, z = beast.position.Z }
					expect(WorldLayout.inRectangle(at, rock.center, rock.size)).toBe(false)
				end
			end
			ServerHarness.step(h, 0.2)
		end
		expect(seen > 30).toBe(true)
	end)
end)

describe("Rocks on the map", function()
	it("draws every rock of Canyon as a solid part standing on the ground", function()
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
		local config = assert(Biomes.Canyon.Rocks, "Canyon has rocks")
		local canyon = assert(h.root:FindFirstChild("Canyon", true), "expected Canyon")
		local rocks: { BasePart } = {}
		for _, item in canyon:GetDescendants() do
			if item:IsA("BasePart") and item.Name == "Rock" then
				table.insert(rocks, item)
			end
		end

		local zones = SpawnRules.rocks(SEED, "Canyon")
		expect(#rocks).toBe(#zones)
		for index, rock in rocks do
			local zone = zones[index]
			expect({ rock.Anchored, rock.CanCollide, rock.CollisionGroup }).toEqual({
				true,
				true,
				"Default",
			})
			expect(rock.Material).toBe(Enum.Material.Rock)
			-- A part's size and place are 32-bit floats.
			expect(rock.Position.X).toBeCloseTo(zone.center.x, 3)
			expect(rock.Position.Z).toBeCloseTo(zone.center.z, 3)
			expect(rock.Size.X).toBeCloseTo(zone.size.x, 3)
			expect(rock.Size.Z).toBeCloseTo(zone.size.z, 3)
			expect(rock.Position.Y + rock.Size.Y / 2).toBeCloseTo(config.Height, 3)
			expect(rock.Position.Y - rock.Size.Y / 2 <= 0).toBe(true)
		end
	end)
end)
