--!strict
-- Tests for Guards: the mother of a Rare or better wakes up behind who takes it, takes sleep from its bar
-- when she catches them, never the beast, and goes back to sleep at the gate (spec 009, L).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Guards)
local NightConfig = require(ReplicatedStorage.Shared.Config.Night)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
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
local RARE = "meadow_rare"
-- In Meadow, far from every pothole.
local MEADOW = Vector3.new(0, 3, -300)
local TRAINED = 1000

local h: ServerHarness.Harness

local function guards(): { Model }
	local found: { Model } = {}
	for _, item in h.root:GetDescendants() do
		if item:IsA("Model") and CollectionService:HasTag(item, "Guard") then
			table.insert(found, item)
		end
	end
	return found
end

local function boot(options: { guards: boolean? }?)
	local on = if options then options.guards else true
	h = ServerHarness.boot({ world = true, guards = on })
end

-- The player of `session` captures a beast of `species` beside them.
local function capture(session: Session, species: string)
	local beastId = h.ctx.Beasts.spawn(species, MEADOW)
	ServerHarness.act(h, session, "CaptureStart", { beastId = beastId })
	h.clock:advance(TripConfig.CaptureHoldSeconds)
	ServerHarness.act(h, session, "CaptureFinish", { beastId = beastId })
	expect(h.ctx.Trip.countOf(session)).toBe(1)
end

-- A player with `speed`, or enough of it for an easy way home, who takes a beast of `species` in Meadow.
local function take(userId: number, species: string, speed: number?): (Player, Session)
	local player, session = ServerHarness.enter(h, userId, MEADOW)
	h.ctx.Treadmill.addSpeed(session, speed or TRAINED)
	capture(session, species)
	return player, session
end

-- What the player was told of the guard, in order.
local function told(player: Player): { string }
	local events: { string } = {}
	for _, payload in h.notices[player] or {} do
		-- Reason: the harness's own transport only takes the notices of the services.
		local notice = payload :: { kind: string, event: string? }
		if notice.kind == "guard" and notice.event then
			table.insert(events, notice.event)
		end
	end
	return events
end

local function sleepOf(session: Session): number
	return SleepRules.meterAt(h.ctx.Trip.metersOf(session)[1], h.clock:now())
end

-- Lets time pass, a check at a time, until the guard is in `state` or `most` seconds went by.
local function runUntil(state: string, most: number)
	local left = most
	while left > 0 and not (guards()[1] and guards()[1]:GetAttribute("State") == state) do
		ServerHarness.step(h, Config.CheckSeconds)
		left -= Config.CheckSeconds
	end
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Guards wake up", function()
	it("sleeps on while the configuration has them off", function()
		h = ServerHarness.boot({ world = true })
		expect(Config.Enabled).toBe(false)

		take(USER_ID, RARE)
		ServerHarness.run(h, 1)

		expect(#guards()).toBe(0)
	end)

	it("gets up behind who takes a Rare, and tells them", function()
		boot()
		local player = take(USER_ID, RARE)

		local model = guards()[1]
		assert(model and model.PrimaryPart, "expected a guard with its body")
		expect(model:GetAttribute("Species")).toBe(RARE)
		expect(model:GetAttribute("Prey")).toBe(USER_ID)
		expect(model:GetAttribute("State")).toBe("Rise")
		expect(model.PrimaryPart.Position.Z).toBeCloseTo(MEADOW.Z - Config.StartStuds)
		expect(told(player)).toEqual({ "woke" })
	end)

	it("leaves who takes a common one alone", function()
		boot()
		take(USER_ID, "meadow_common")
		ServerHarness.run(h, 1)
		expect(#guards()).toBe(0)
	end)

	it("leaves who is still in the tutorial alone", function()
		boot()
		local _, session = ServerHarness.enter(h, USER_ID, MEADOW)
		h.ctx.Treadmill.addSpeed(session, TRAINED)
		assert(session.profile, "expected a profile").tutorialStep = 4
		capture(session, RARE)
		expect(#guards()).toBe(0)
	end)

	it("leaves alone who would hardly get that beast home without her", function()
		boot()
		take(USER_ID, RARE, 150)
		expect(#guards()).toBe(0)
	end)
end)

describe("Guards bite", function()
	it("takes 8 from the bar of who stands still, and sits down", function()
		boot()
		local player, session = take(USER_ID, RARE)
		local bar = h.ctx.Trip.metersOf(session)[1]

		runUntil("Sit", 20)

		expect(guards()[1]:GetAttribute("State")).toBe("Sit")
		local alone = SleepRules.meterAt(bar, h.clock:now())
		expect(sleepOf(session)).toBeCloseTo(alone - TripConfig.Bumps.guard, 4)
		expect(h.notices[player]).toContainEqual({ kind = "bump", hazard = "guard" })
	end)

	it("never wakes the beast up", function()
		boot()
		local _, session = take(USER_ID, RARE)
		-- One bump from awake.
		for _ = 1, 4 do
			h.ctx.Hazards.bump(session, "ram")
		end
		local low = sleepOf(session)
		expect(low < TripConfig.ProtectedSleep + TripConfig.Bumps.guard).toBe(true)

		h.ctx.Hazards.bump(session, "guard")

		expect(sleepOf(session)).toBeCloseTo(math.min(low, TripConfig.ProtectedSleep), 4)
		expect(h.ctx.Trip.countOf(session)).toBe(1)
	end)

	it("only runs after who took the beast", function()
		boot()
		local _, session = take(USER_ID, RARE)
		local at = MEADOW + Vector3.new(0, 0, -Config.StartStuds)
		local _, other = HazardSteps.carry(h, USER_ID + 1, at, "meadow_common")
		local bar = h.ctx.Trip.metersOf(other)[1]

		runUntil("Sit", 20)

		expect(h.ctx.Trip.metersOf(other)[1]).toEqual(bar)
		expect(sleepOf(session) < 100).toBe(true)
	end)
end)

describe("Guards and a Second Chance", function()
	it("waits while the offer is open, and goes on once it saved the beast", function()
		boot()
		h.marketplace:sell("SecondChance")
		local player, session = take(USER_ID, RARE)
		for _ = 1, 5 do
			h.ctx.Hazards.bump(session, "ram")
		end
		ServerHarness.step(h, 0.25)
		expect(ServerHarness.lastState(h, player, "escape")).never.toBeNil()

		runUntil("Sit", TripConfig.EscapeWindowSeconds - 1)
		expect(guards()[1]:GetAttribute("State")).never.toBe("Sit")

		expect(h.ctx.Trip.rescue(session)).toBe(true)
		runUntil("Sit", 10)
		expect(guards()[1]:GetAttribute("State")).toBe("Sit")
		expect(h.notices[player]).toContainEqual({ kind = "bump", hazard = "guard" })
	end)
end)

describe("Guards go back to sleep", function()
	it("at the gate of the biome, and says who got away clean", function()
		boot()
		local player, session = take(USER_ID, RARE)
		h.ctx.Movement.teleport(session, CFrame.new(0, 3, -50))
		ServerHarness.step(h, Config.CheckSeconds)

		expect(guards()[1]:GetAttribute("State")).toBe("Leave")
		expect(told(player)).toEqual({ "woke", "outran" })
		ServerHarness.run(h, Config.LeaveSeconds + 0.4)
		expect(#guards()).toBe(0)
	end)

	it("does not praise who she caught", function()
		boot()
		local player, session = take(USER_ID, RARE)
		runUntil("Sit", 20)
		h.ctx.Movement.teleport(session, CFrame.new(0, 3, -50))
		ServerHarness.step(h, Config.CheckSeconds)

		expect(guards()[1]:GetAttribute("State")).toBe("Leave")
		expect(told(player)).toEqual({ "woke" })
	end)
end)

describe("Guards when the trip is over", function()
	it("lets another wake up at once for the next one taken", function()
		boot()
		local player, session = take(USER_ID, RARE)
		h.ctx.Trip.cancel(session)
		ServerHarness.step(h, Config.CheckSeconds)
		capture(session, RARE)

		expect(told(player)).toEqual({ "woke", "woke" })
		expect(#guards()).toBe(1)
		expect(guards()[1]:GetAttribute("State")).toBe("Rise")
	end)

	it("go back to sleep, and go with a player who leaves", function()
		boot()
		local _, session = take(USER_ID, RARE)
		h.ctx.Trip.cancel(session)
		ServerHarness.step(h, Config.CheckSeconds)
		expect(guards()[1]:GetAttribute("State")).toBe("Leave")

		local player = take(USER_ID + 1, RARE)
		h.players:leave(player)
		ServerHarness.run(h, Config.LeaveSeconds + 0.4)
		expect(#guards()).toBe(0)
	end)
end)

describe("Guards at night", function()
	it("when night falls, and does not wake up while it lasts", function()
		boot()
		local _, session = take(USER_ID, RARE)
		h.ctx.Night.jump("Normal")
		h.clock:advance(NightConfig.TrialLeadSeconds + 0.5)
		ServerHarness.step(h, Config.CheckSeconds)
		expect(h.ctx.Night.isAsleep()).toBe(true)
		expect(guards()[1]:GetAttribute("State")).toBe("Leave")
		h.ctx.Trip.cancel(session)
		ServerHarness.run(h, Config.LeaveSeconds + 0.4)

		take(USER_ID + 1, RARE)
		expect(#guards()).toBe(0)
	end)
end)
