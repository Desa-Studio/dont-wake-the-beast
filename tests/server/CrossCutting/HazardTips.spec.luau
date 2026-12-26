--!strict
-- Tests for HazardTips (spec 011, AH): the first time a player with a beast gets into a pothole, a pool of mud
-- or a rock, they are told what it is; once each, whatever the visit.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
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

local h: ServerHarness.Harness

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- What the player was told of the ground, in order.
local function told(player: Player): { string }
	local found = {}
	for _, notice: any in h.notices[player] or {} do
		if notice.kind == "watch" then
			table.insert(found, notice.obstacle)
		end
	end
	return found
end

-- A step into `zone` from the side of the plaza: where it starts and where it ends.
local function stepInto(zone: WorldLayout.Zone): (Vector3, Vector3)
	local edge = Vector3.new(zone.center.x, HEIGHT, zone.center.z + zone.size.z / 2)
	return edge + Vector3.zAxis / 2, edge - Vector3.zAxis / 2
end

-- A player who was never told anything carries a beast `at`.
local function carry(at: Vector3): (Player, Session)
	local player, session = HazardSteps.carry(h, USER_ID, at, SPECIES)
	assert(session.profile, "expected a profile").metHazards = nil
	return player, session
end

describe("HazardTips", function()
	it("tells of the potholes the first time only", function()
		local player, session = carry(Vector3.new(0, HEIGHT, -300))
		h.ctx.Hazards.Bumped:Fire(session, "pothole")
		expect(told(player)).toEqual({ "pothole" })
		h.ctx.Hazards.Bumped:Fire(session, "pothole")
		h.ctx.Hazards.Bumped:Fire(session, "rock")
		expect(told(player)).toEqual({ "pothole", "rock" })
	end)

	it("says nothing of a jump, of a wild beast or of a mother", function()
		local player, session = carry(Vector3.new(0, HEIGHT, -300))
		for _, hazard in { "jump", "ram", "guard" } :: { any } do
			h.ctx.Hazards.Bumped:Fire(session, hazard)
		end
		expect(told(player)).toEqual({})
	end)

	it("tells who wades into mud with a beast, though it takes nothing", function()
		local pool = SpawnRules.mud(h.seed or 1, "Swamp")[1]
		local from, to = stepInto(pool)
		local player, session = carry(from)
		HazardSteps.walk(h, player, from, to)
		HazardSteps.walk(h, player, from, to)
		expect(told(player)).toEqual({ "mud" })
		expect(assert(session.profile, "expected a profile").metHazards).toEqual({ mud = true })
	end)

	it("says nothing to who carries nothing", function()
		local pool = SpawnRules.mud(h.seed or 1, "Swamp")[1]
		local from, to = stepInto(pool)
		local player, session = ServerHarness.enter(h, USER_ID, from)
		assert(session.profile, "expected a profile").metHazards = nil
		HazardSteps.walk(h, player, from, to)
		expect(told(player)).toEqual({})
	end)
end)

describe("HazardTips and the noise of running", function()
	-- On the plaza, away from the beasts of Meadow.
	local PLAZA = Vector3.new(0, HEIGHT, -40)

	-- The player of `session` runs for a moment where they are.
	local function sprint(session: Session)
		h.ctx.Movement.setSprint(session, true)
		ServerHarness.run(h, 1)
		h.ctx.Movement.setSprint(session, false)
	end

	it("tells who runs near a beast that sleeps, the first time only", function()
		h.ctx.Beasts.spawn(SPECIES, PLAZA + Vector3.new(6, 0, 0))
		local player, session = ServerHarness.enter(h, USER_ID, PLAZA)
		local profile = assert(session.profile, "expected a profile")
		profile.metHazards = nil
		ServerHarness.run(h, 1)
		expect(told(player)).toEqual({})
		sprint(session)
		expect(told(player)).toEqual({ "noise" })
		expect(profile.metHazards).toEqual({ noise = true })
		ServerHarness.run(h, 20)
		sprint(session)
		expect(told(player)).toEqual({ "noise" })
	end)

	it("says nothing to who runs home with a beast: they should", function()
		h.ctx.Beasts.spawn(SPECIES, PLAZA + Vector3.new(6, 0, 0))
		local player, session = carry(PLAZA)
		sprint(session)
		expect(table.find(told(player), "noise")).toBeNil()
	end)
end)

describe("HazardTips and what was saved", function()
	it("does not tell again who came back with what they were told saved", function()
		local player, session = carry(Vector3.new(0, HEIGHT, -300))
		assert(session.profile, "expected a profile").metHazards = { pothole = true }
		h.ctx.Hazards.Bumped:Fire(session, "pothole")
		expect(told(player)).toEqual({})
	end)

	it("starts over with a saved list that is not one", function()
		local player, session = carry(Vector3.new(0, HEIGHT, -300))
		-- Reason: saved data may hold anything.
		assert(session.profile, "expected a profile").metHazards = 7 :: any
		h.ctx.Hazards.Bumped:Fire(session, "pothole")
		expect(told(player)).toEqual({ "pothole" })
	end)
end)
