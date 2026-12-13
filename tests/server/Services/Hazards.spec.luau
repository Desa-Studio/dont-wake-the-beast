--!strict
-- Tests for Hazards: a player carrying a beast who runs into a pothole or jumps, as the server
-- sees them, is bumped.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session
type Harness = ServerHarness.Harness

local SPECIES = "meadow_common"
local HEIGHT = 3
local FRAME_SECONDS = 1 / 60
-- A long step at sprint speed on a slow frame: it reaches the second row of the first pair,
-- whose potholes leave the middle of the first one free, and stops short of the next pair.
local SPRINT_STEP = 20

local h: Harness
local bumps: { TripTypes.Hazard }

-- The first whole pothole of the harness's seed: the walls cut the ones at the ends of a row.
local function firstPothole(harness: Harness): WorldLayout.Zone
	for _, zone in SpawnRules.potholes(harness.seed or 1, "Meadow") do
		if zone.size.x == Biomes.Meadow.Potholes.Width then
			return zone
		end
	end
	error("expected a whole pothole")
end

-- A spot `offset` studs along z from the middle of the first pothole: towards the plaza when
-- positive, away from it when negative.
local function nearPothole(offset: number): Vector3
	local zone = firstPothole(h)
	return Vector3.new(zone.center.x, HEIGHT, zone.center.z + offset)
end

-- Two studs short of the first pothole, on the side of the plaza.
local function besidePothole(): Vector3
	return nearPothole(firstPothole(h).size.z / 2 + 2)
end

-- A player standing beside the first pothole with a beast in their arms.
local function carry(harness: Harness, userId: number): (Player, Session)
	local start = besidePothole()
	local beastId = harness.ctx.Beasts.spawn(SPECIES, start)
	local player, session = ServerHarness.enter(harness, userId, start)
	expect(ServerHarness.act(harness, session, "CaptureStart", { beastId = beastId }).ok).toBe(true)
	harness.clock:advance(TripConfig.CaptureHoldSeconds)
	expect(ServerHarness.act(harness, session, "CaptureFinish", { beastId = beastId }).ok).toBe(
		true
	)
	return player, session
end

-- Puts the character of `player` at `from`, runs a frame, puts it at `to` and runs another.
local function walk(harness: Harness, player: Player, from: Vector3, to: Vector3)
	ServerHarness.moveTo(harness, player, from)
	ServerHarness.step(harness, FRAME_SECONDS)
	ServerHarness.moveTo(harness, player, to)
	ServerHarness.step(harness, FRAME_SECONDS)
end

-- Puts the character of `player` in a folder of the Workspace, free to move, and returns its
-- Humanoid: an anchored root never enters the Jumping state.
local function standInWorkspace(player: Player): Humanoid
	local character = assert(player.Character, "expected a character")
	assert(character.PrimaryPart, "expected a root part").Anchored = false
	h.root.Parent = Workspace
	character.Parent = h.root
	task.wait()
	return assert(character:FindFirstChildOfClass("Humanoid"), "expected a Humanoid")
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

describe("Hazards potholes", function()
	it("emits Bumped pothole once when a carrying player walks into a pothole", function()
		local player = carry(h, 8000000001)

		walk(h, player, besidePothole(), nearPothole(0))

		expect(bumps).toEqual({ "pothole" })
	end)

	it("does not emit again while the player stays inside", function()
		local player = carry(h, 8000000001)
		walk(h, player, besidePothole(), nearPothole(0))

		walk(h, player, nearPothole(1), nearPothole(-1))

		expect(bumps).toEqual({ "pothole" })
	end)

	it("emits nothing for a player who carries nothing", function()
		local player = ServerHarness.enter(h, 8000000001, besidePothole())

		walk(h, player, besidePothole(), nearPothole(0))

		expect(bumps).toEqual({})
	end)

	it("catches a pothole crossed in a single frame at sprint speed", function()
		local player = carry(h, 8000000001)
		local depth = firstPothole(h).size.z

		walk(h, player, nearPothole(depth / 2 + 1), nearPothole(-depth / 2 - 1))

		expect(bumps).toEqual({ "pothole" })
	end)
end)

describe("Hazards jumps", function()
	it("emits Bumped jump when a carrying player jumps", function()
		local humanoid = standInWorkspace(carry(h, 8000000001))

		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
		-- The engine reports the state on a later frame, one or several under load.
		for _ = 1, 30 do
			if #bumps > 0 then
				break
			end
			task.wait()
		end

		expect(bumps).toEqual({ "jump" })
	end)
end)

describe("Hazards steps that are not walking", function()
	it("forgets where a player was when their character respawns", function()
		local player = carry(h, 8000000001)
		walk(h, player, besidePothole(), besidePothole())
		h.players:spawn(player)

		-- The new character is across the pothole before the next frame.
		ServerHarness.moveTo(h, player, nearPothole(-firstPothole(h).size.z / 2 - 1))
		ServerHarness.step(h, FRAME_SECONDS)

		expect(bumps).toEqual({})
	end)

	it("ignores a jump of position longer than a step, as a teleport does", function()
		local player = carry(h, 8000000001)

		walk(h, player, besidePothole(), nearPothole(-60))

		expect(bumps).toEqual({})
	end)

	it("still counts a pothole on a long sprint step under the step limit", function()
		local player = carry(h, 8000000001)
		local from = besidePothole()
		expect(SPRINT_STEP < WorldConfig.MaxStepStuds).toBe(true)

		walk(h, player, from, from - Vector3.new(0, 0, SPRINT_STEP))

		expect(bumps).toEqual({ "pothole" })
	end)
end)

describe("Hazards edge cases", function()
	it("emits again when the player walks out and back into the same pothole", function()
		local player = carry(h, 8000000001)
		walk(h, player, besidePothole(), nearPothole(0))
		walk(h, player, nearPothole(0), besidePothole())

		walk(h, player, besidePothole(), nearPothole(0))

		expect(bumps).toEqual({ "pothole", "pothole" })
	end)

	it("skips a character without a root, then counts again once it has one", function()
		local player = carry(h, 8000000001)
		local character = assert(player.Character, "expected a character")
		local root = assert(character.PrimaryPart, "expected a root part")
		root.Parent = nil
		walk(h, player, besidePothole(), nearPothole(0))
		root.Parent = character
		character.PrimaryPart = root

		walk(h, player, nearPothole(0), nearPothole(0))
		walk(h, player, besidePothole(), nearPothole(0))

		expect(bumps).toEqual({ "pothole" })
	end)
end)
