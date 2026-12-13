--!strict
-- Tests for Hazards: a player carrying a beast who runs into a pothole or jumps, as the server
-- sees them, is bumped.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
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

local h: Harness
local bumps: { TripTypes.Hazard }

-- The first pothole of the harness's seed.
local function firstPothole(harness: Harness): WorldLayout.Zone
	return SpawnRules.potholes(harness.seed or 1, "Meadow")[1]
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
		task.wait()

		expect(bumps).toEqual({ "jump" })
	end)
end)
