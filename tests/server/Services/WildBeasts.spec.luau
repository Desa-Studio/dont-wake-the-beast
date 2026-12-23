--!strict
-- Tests for WildBeasts: the wild beasts of Canyon ram whoever carries a load within RamReach, at
-- most every RamCooldownSeconds, and the server only publishes where each one patrols (D80).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local PatrolRules = require(ReplicatedStorage.Shared.Rules.PatrolRules)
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

local USER_ID = 8000000001
local SPECIES = "meadow_common"
local HEIGHT = 3
-- In Meadow, far from every plot and pothole: where the beast is captured.
local MEADOW = Vector3.new(0, HEIGHT, -300)

local h: ServerHarness.Harness
local bumps: { TripTypes.Hazard }
-- How far the clock the clients share is ahead of the one of the server.
local sharedAhead: number

-- The models of the wild beasts under the harness's root, by name.
local function wildModels(): { Model }
	local found: { Model } = {}
	for _, item in h.root:GetDescendants() do
		if item:IsA("Model") and CollectionService:HasTag(item, "WildBeast") then
			table.insert(found, item)
		end
	end
	return found
end

-- The number attribute `name` of `model`.
local function numberOf(model: Model, name: string): number
	local value = model:GetAttribute(name)
	assert(type(value) == "number", `expected the attribute {name}`)
	return value
end

-- Where the wild beast of `model` is `later` seconds from now, `aside` studs along z from it.
local function besideWild(model: Model, later: number, aside: number): Vector3
	local center = { x = numberOf(model, "CenterX"), z = numberOf(model, "CenterZ") }
	local at = PatrolRules.positionAt(
		center,
		numberOf(model, "Length"),
		numberOf(model, "Seconds"),
		numberOf(model, "Phase"),
		h.clock:now() + sharedAhead + later
	)
	return Vector3.new(at.x, HEIGHT, at.z + aside)
end

-- Puts the player of `session` `aside` studs from where the first wild beast will be in a check,
-- and lets that check pass.
local function meetWild(session: Session, aside: number)
	local spot = besideWild(wildModels()[1], 0.25, aside)
	h.ctx.Movement.teleport(session, CFrame.new(spot))
	ServerHarness.step(h, 0.25)
end

local function boot(options: ServerHarness.Options)
	h = ServerHarness.boot(options)
	bumps, sharedAhead = {}, options.sharedAhead or 0
	h.ctx.Hazards.Bumped:Connect(function(_session: Session, hazard: TripTypes.Hazard)
		table.insert(bumps, hazard)
	end)
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("WildBeasts ram", function()
	it("rams a player who carries within reach and takes 20", function()
		boot({ world = true })
		local _, session = HazardSteps.carry(h, USER_ID, MEADOW, SPECIES)
		local bar = h.ctx.Trip.metersOf(session)[1]

		meetWild(session, TripConfig.RamReach - 0.5)

		expect(bumps).toEqual({ "ram" })
		local now = SleepRules.meterAt(h.ctx.Trip.metersOf(session)[1], h.clock:now())
		local alone = SleepRules.meterAt(bar, h.clock:now())
		expect(now).toBeCloseTo(alone - TripConfig.Bumps.ram, 5)
	end)

	it("leaves a player out of its reach alone", function()
		boot({ world = true })
		local _, session = HazardSteps.carry(h, USER_ID, MEADOW, SPECIES)

		meetWild(session, TripConfig.RamReach + 0.5)

		expect(bumps).toEqual({})
	end)

	it("waits 5 s before ramming the same player again", function()
		boot({ world = true })
		local _, session = HazardSteps.carry(h, USER_ID, MEADOW, SPECIES)

		meetWild(session, 0)
		h.clock:advance(TripConfig.RamCooldownSeconds - 1)
		meetWild(session, 0)
		expect(bumps).toEqual({ "ram" })

		h.clock:advance(1)
		meetWild(session, 0)
		expect(bumps).toEqual({ "ram", "ram" })
	end)

	it("leaves a player without cargo alone", function()
		boot({ world = true })
		local _, session = ServerHarness.enter(h, USER_ID, MEADOW)

		meetWild(session, 0)

		expect(bumps).toEqual({})
	end)
end)

describe("WildBeasts clocks and failures", function()
	it("rams where the clients draw it, by the clock they share", function()
		-- A quarter of the way there and back away: by the other clock the beast is far from here.
		local wild = assert(Biomes.Canyon.Wild, "Canyon has wild beasts")
		boot({ world = true, sharedAhead = 50 * wild.Seconds + wild.Seconds / 2 })
		local _, session = HazardSteps.carry(h, USER_ID, MEADOW, SPECIES)

		meetWild(session, 0)
		expect(bumps).toEqual({ "ram" })

		h.clock:advance(TripConfig.RamCooldownSeconds - 1)
		meetWild(session, 0)
		expect(bumps).toEqual({ "ram" })
		h.clock:advance(1)
		meetWild(session, 0)
		expect(bumps).toEqual({ "ram", "ram" })
	end)

	it("counts every check that fails and warns once per player", function()
		boot({ world = true })
		local Log = require(ReplicatedStorage.Shared.Infra.Log)
		local warned = jest.spyOn(Log, "warn").mockImplementation(function() end)
		HazardSteps.carry(h, USER_ID, MEADOW, SPECIES)
		jest.spyOn(h.ctx.Trip, "countOf").mockImplementation(function(): number
			error("no cargo to read")
		end)
		local before = Log.counter("WildBeasts", "check_failed")

		for _ = 1, 3 do
			ServerHarness.step(h, 0.25)
		end

		expect(Log.counter("WildBeasts", "check_failed") - before).toBe(3)
		local ours = 0
		for _, call in warned.mock.calls do
			ours += if call[1] == "WildBeasts" then 1 else 0
		end
		expect(ours).toBe(1)
	end)
end)

describe("WildBeasts models", function()
	it("publishes each patrol of every biome on an anchored model nothing bumps into", function()
		boot({ world = true })
		local patrols: { { wild: Biomes.WildConfig, center: WorldLayout.Point } } = {}
		for _, biome in WorldLayout.biomes() do
			for _, center in SpawnRules.patrols(1, biome) do
				local wild = assert(Biomes[biome].Wild, `{biome} has wild beasts`)
				table.insert(patrols, { wild = wild, center = center })
			end
		end
		local models = wildModels()

		expect(#models).toBe(#patrols)
		for index, model in models do
			local body = assert(model.PrimaryPart, "expected a body")
			local wild, center = patrols[index].wild, patrols[index].center
			expect(model:GetAttribute("Species")).toBe(wild.Species)
			expect(numberOf(model, "CenterX")).toBeCloseTo(center.x, 5)
			expect(numberOf(model, "CenterZ")).toBeCloseTo(center.z, 5)
			expect({ numberOf(model, "Length"), numberOf(model, "Seconds") }).toEqual({
				wild.Length,
				wild.Seconds,
			})
			expect({ body.Anchored, body.CanCollide, body.CanTouch, body.CanQuery }).toEqual({
				true,
				false,
				false,
				false,
			})
			expect(model:FindFirstChildWhichIsA("Humanoid", true)).toBeNil()
		end
	end)

	it("builds no wild beast without Canyon", function()
		-- The copy of WorldLayout the services load, in a world where Canyon was cut.
		local fresh = require(ReplicatedStorage.Shared.Rules.WorldLayout)
		jest.spyOn(fresh, "biomes").mockReturnValue({ "Meadow", "Swamp" })

		boot({ world = true })

		expect(#wildModels()).toBe(0)
	end)
end)
