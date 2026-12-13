--!strict
-- Tests for Hazards in every biome (D80): the potholes of Swamp bump as those of Meadow, and a
-- step counts only when one frame can walk it: BaseWalkSpeed × MaxFactor × dt + StepSlackStuds.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local MovementConfig = require(ReplicatedStorage.Shared.Config.Movement)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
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

local USER_ID = 8000000001
local SPECIES = "meadow_common"
local HEIGHT = 3
local FRAME_SECONDS = HazardSteps.FRAME_SECONDS

local h: ServerHarness.Harness
local bumps: { TripTypes.Hazard }
-- Reason: required after `jest.resetModules`, so it is the copy Hazards calls.
local ZoneRules: any

-- The first whole pothole of `biome` for the harness's seed: the walls cut those at the ends.
local function firstPothole(biome: string): WorldLayout.Zone
	for _, zone in SpawnRules.potholes(h.seed or 1, biome) do
		if zone.size.x == Biomes[biome].Potholes.Width then
			return zone
		end
	end
	error(`expected a whole pothole in {biome}`)
end

-- A spot `offset` studs along z from the middle of the first pothole of `biome`: towards the
-- plaza when positive.
local function nearPothole(biome: string, offset: number): Vector3
	local zone = firstPothole(biome)
	return Vector3.new(zone.center.x, HEIGHT, zone.center.z + offset)
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	ZoneRules = require(ReplicatedStorage.Shared.Rules.ZoneRules)
	h = ServerHarness.boot()
	bumps = {}
	h.ctx.Hazards.Bumped:Connect(function(_session: Session, hazard: TripTypes.Hazard)
		table.insert(bumps, hazard)
	end)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Hazards in Swamp", function()
	it("bumps on a Swamp pothole", function()
		local edge = firstPothole("Swamp").size.z / 2
		local player = HazardSteps.carry(h, USER_ID, nearPothole("Swamp", edge + 0.5), SPECIES)

		HazardSteps.walk(
			h,
			player,
			nearPothole("Swamp", edge + 0.5),
			nearPothole("Swamp", edge - 0.2)
		)

		expect(bumps).toEqual({ "pothole" })
	end)
end)

describe("Hazards between the biomes", function()
	it("skips the pothole check of a step far from the potholes of every biome", function()
		-- Halfway between the last pothole of Meadow and the first of Swamp: the beast bands.
		local from = Vector3.new(0, HEIGHT, -300)
		local player = HazardSteps.carry(h, USER_ID, from, SPECIES)
		local entered = jest.spyOn(ZoneRules, "entered")

		HazardSteps.walk(h, player, from, from - Vector3.new(0, 0, 0.7), FRAME_SECONDS)

		expect(entered).never.toHaveBeenCalled()
		expect(bumps).toEqual({})
	end)
end)

describe("Hazards step per frame", function()
	it("does not count a step longer than one frame can walk", function()
		local edge = firstPothole("Meadow").size.z / 2
		local from = nearPothole("Meadow", edge + 1)
		local player = HazardSteps.carry(h, USER_ID, from, SPECIES)

		-- 20 studs in a sixtieth of a second: a teleport or a push, not a walk (D80).
		HazardSteps.walk(h, player, from, from - Vector3.new(0, 0, 20), FRAME_SECONDS)

		expect(bumps).toEqual({})
	end)

	it("counts a fast step that a frame can walk", function()
		local most = MovementConfig.BaseWalkSpeed * MovementConfig.MaxFactor * FRAME_SECONDS
		local edge = firstPothole("Meadow").size.z / 2
		local from = nearPothole("Meadow", edge + 0.35)
		local player = HazardSteps.carry(h, USER_ID, from, SPECIES)

		-- 0.7 studs, under the 16 × 3 / 60 = 0.8 a sprinting player covers in that frame.
		expect(0.7 < most + WorldConfig.StepSlackStuds).toBe(true)
		HazardSteps.walk(h, player, from, from - Vector3.new(0, 0, 0.7), FRAME_SECONDS)

		expect(bumps).toEqual({ "pothole" })
	end)
end)
