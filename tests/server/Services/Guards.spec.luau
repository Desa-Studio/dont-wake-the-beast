--!strict
-- Tests for Guards: the mother of a Rare or better wakes up behind who takes it, takes sleep from its bar
-- when she catches them, never the beast, and goes back to sleep at the gate (spec 009, L).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Guards)
local NightConfig = require(ReplicatedStorage.Shared.Config.Night)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local Steps = require(ReplicatedStorage.Tests.server.Services.GuardSteps)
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
local MEADOW, TRAINED = Steps.MEADOW, Steps.TRAINED

local h: ServerHarness.Harness

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Guards wake up", function()
	it("sleeps on where nobody lets them out", function()
		expect(Config.Enabled).toBe(true)
		h = Steps.boot(0)

		Steps.take(h, USER_ID, RARE)
		ServerHarness.run(h, 1)

		expect(#Steps.guards(h)).toBe(0)
	end)

	it("gets up behind who takes a Rare, and tells them", function()
		h = Steps.boot()
		local player = Steps.take(h, USER_ID, RARE)

		local model = Steps.guards(h)[1]
		assert(model and model.PrimaryPart, "expected a guard with its body")
		expect(model:GetAttribute("Species")).toBe(RARE)
		expect(model:GetAttribute("Prey")).toBe(USER_ID)
		expect(model:GetAttribute("State")).toBe("Rise")
		expect(model.PrimaryPart.Position.Z).toBeCloseTo(MEADOW.Z - Config.StartStuds)
		expect(Steps.told(h, player)).toEqual({ "woke" })
	end)
end)

describe("Guards leave alone", function()
	it("some of the players", function()
		h = Steps.boot(0.4)
		local _, session = ServerHarness.enter(h, USER_ID, MEADOW)
		h.ctx.Treadmill.addSpeed(session, TRAINED)
		assert(session.profile, "expected a profile").metMom = true
		local came = 0
		for _ = 1, 40 do
			Steps.capture(h, session, RARE)
			came += #Steps.guards(h)
			h.ctx.Trip.cancel(session)
			ServerHarness.run(h, Config.LeaveSeconds + 0.4)
		end
		expect(came > 8 and came < 26).toBe(true)
	end)

	it("who takes a common one", function()
		h = Steps.boot()
		Steps.take(h, USER_ID, "meadow_common")
		ServerHarness.run(h, 1)
		expect(#Steps.guards(h)).toBe(0)
	end)

	it("who is still in the tutorial", function()
		h = Steps.boot()
		local _, session = ServerHarness.enter(h, USER_ID, MEADOW)
		h.ctx.Treadmill.addSpeed(session, TRAINED)
		assert(session.profile, "expected a profile").tutorialStep = 5
		Steps.capture(h, session, RARE)
		expect(#Steps.guards(h)).toBe(0)
	end)

	it("who would hardly get that beast home without her", function()
		h = Steps.boot()
		Steps.take(h, USER_ID, RARE, 150)
		expect(#Steps.guards(h)).toBe(0)
	end)
end)

describe("Guards bite", function()
	it("takes 8 from the bar of who stands still, and sits down", function()
		h = Steps.boot()
		local player, session = Steps.take(h, USER_ID, RARE)
		local bar = h.ctx.Trip.metersOf(session)[1]

		Steps.runUntil(h, "Sit", 20)

		expect(Steps.guards(h)[1]:GetAttribute("State")).toBe("Sit")
		local alone = SleepRules.meterAt(bar, h.clock:now())
		expect(Steps.sleepOf(h, session)).toBeCloseTo(alone - TripConfig.Bumps.guard, 4)
		expect(h.notices[player]).toContainEqual({ kind = "bump", hazard = "guard" })
	end)

	it("never wakes the beast up", function()
		h = Steps.boot()
		local _, session = Steps.take(h, USER_ID, RARE)
		Steps.seeAgain(h, session)
		-- One bump from awake.
		while Steps.sleepOf(h, session) > TripConfig.ProtectedSleep + 7 do
			h.ctx.Hazards.bump(session, "ram")
		end
		local low = Steps.sleepOf(h, session)
		expect(low < TripConfig.ProtectedSleep + TripConfig.Bumps.guard).toBe(true)

		h.ctx.Hazards.bump(session, "guard")

		expect(Steps.sleepOf(h, session)).toBeCloseTo(math.min(low, TripConfig.ProtectedSleep), 4)
		expect(h.ctx.Trip.countOf(session)).toBe(1)
	end)
end)

-- What the player of `session` bumps into from now on.
local function bumpsOf(session: Session): { string }
	local bumps: { string } = {}
	h.ctx.Hazards.Bumped:Connect(function(who: Session, hazard: string)
		if who == session then
			table.insert(bumps, hazard)
		end
	end)
	return bumps
end

-- `player` walks into the first pothole of Meadow, jumps and is rammed.
local function stumble(player: Player, session: Session)
	local hole = SpawnRules.potholes(h.seed or 1, "Meadow")[1]
	local inside = Vector3.new(hole.center.x, 3, hole.center.z)
	local beside = inside + Vector3.new(0, 0, hole.size.z / 2 + 0.5)
	HazardSteps.walk(h, player, beside, inside)
	ServerHarness.jump(h, player)
	h.ctx.Hazards.bump(session, "ram")
end

describe("Guards while the camera looks back at them", function()
	it("have nothing on the way count until the player sees it again", function()
		h = Steps.boot()
		local player, session = Steps.take(h, USER_ID, RARE)
		local bumps = bumpsOf(session)

		stumble(player, session)
		expect(Steps.guards(h)[1]:GetAttribute("State")).toBe("Rise")
		expect(bumps).toEqual({})
		Steps.runUntil(h, "Run", 5)
		stumble(player, session)
		expect(bumps).toEqual({})

		Steps.seeAgain(h, session)
		stumble(player, session)
		expect(bumps).toEqual({ "pothole", "jump", "ram" })
	end)

	it("bite all the same", function()
		h = Steps.boot()
		local _, session = Steps.take(h, USER_ID, RARE)
		local bumps = bumpsOf(session)
		h.ctx.Hazards.bump(session, "guard")
		expect(bumps).toEqual({ "guard" })
	end)

	it("leave the bumps of everybody else as they are", function()
		h = Steps.boot()
		Steps.take(h, USER_ID, RARE)
		local player, other = HazardSteps.carry(h, USER_ID + 1, MEADOW, "meadow_common")
		local bumps = bumpsOf(other)

		stumble(player, other)

		expect(bumps).toEqual({ "pothole", "jump", "ram" })
	end)
end)

describe("Guards while they run after somebody", function()
	it("have the potholes take less and no longer after", function()
		h = Steps.boot()
		local _, session = Steps.take(h, USER_ID, RARE)
		local function pothole(): number
			local before = Steps.sleepOf(h, session)
			h.ctx.Hazards.bump(session, "pothole")
			return before - Steps.sleepOf(h, session)
		end
		Steps.seeAgain(h, session)
		expect(h.ctx.Guards.isAfter(session)).toBe(true)
		expect(pothole()).toBeCloseTo(TripConfig.Bumps.pothole * TripConfig.ChasedBumps, 4)

		h.ctx.Movement.teleport(session, CFrame.new(0, 3, -50))
		ServerHarness.step(h, Config.CheckSeconds)
		expect(h.ctx.Guards.isAfter(session)).toBe(false)
		expect(pothole()).toBeCloseTo(TripConfig.Bumps.pothole, 4)
	end)

	it("run after nobody else", function()
		h = Steps.boot()
		local _, session = Steps.take(h, USER_ID, RARE)
		local at = MEADOW + Vector3.new(0, 0, -Config.StartStuds)
		local _, other = HazardSteps.carry(h, USER_ID + 1, at, "meadow_common")
		local bar = h.ctx.Trip.metersOf(other)[1]

		Steps.runUntil(h, "Sit", 20)

		expect(h.ctx.Trip.metersOf(other)[1]).toEqual(bar)
		expect(Steps.sleepOf(h, session) < 100).toBe(true)
	end)
end)

describe("Guards and a Second Chance", function()
	it("waits while the offer is open, and goes on once it saved the beast", function()
		h = Steps.boot()
		h.marketplace:sell("SecondChance")
		local player, session = Steps.take(h, USER_ID, RARE)
		Steps.seeAgain(h, session)
		while Steps.sleepOf(h, session) > 0 do
			h.ctx.Hazards.bump(session, "ram")
		end
		ServerHarness.step(h, 0.25)
		expect(ServerHarness.lastState(h, player, "escape")).never.toBeNil()

		Steps.runUntil(h, "Sit", TripConfig.EscapeWindowSeconds - 1)
		expect(Steps.guards(h)[1]:GetAttribute("State")).never.toBe("Sit")

		expect(h.ctx.Trip.rescue(session)).toBe(true)
		Steps.runUntil(h, "Sit", 10)
		expect(Steps.guards(h)[1]:GetAttribute("State")).toBe("Sit")
		expect(h.notices[player]).toContainEqual({ kind = "bump", hazard = "guard" })
	end)
end)

describe("Guards go back to sleep", function()
	it("when their beast is gone, whatever else is in the cart", function()
		h = Steps.boot()
		local player, session = Steps.take(h, USER_ID, RARE)
		local before = h.ctx.Wallet.balanceOf(session)
		jest.spyOn(h.ctx.Trip, "cargoOf").mockReturnValue({ "another" })
		jest.spyOn(h.ctx.Trip, "countOf").mockReturnValue(1)
		ServerHarness.step(h, Config.CheckSeconds)

		expect(Steps.guards(h)[1]:GetAttribute("State")).toBe("Leave")
		expect(Steps.told(h, player)).toEqual({ "woke" })
		expect(h.ctx.Wallet.balanceOf(session)).toBe(before)
	end)
end)

describe("Guards at the gate", function()
	it("go back to sleep, and say who got away clean", function()
		h = Steps.boot()
		local player, session = Steps.take(h, USER_ID, RARE)
		local before = h.ctx.Wallet.balanceOf(session)
		Steps.getAway(h, session)

		expect(Steps.guards(h)[1]:GetAttribute("State")).toBe("Leave")
		expect(Steps.told(h, player)).toEqual({ "woke", "outran" })
		local rate = EconomyRules.beastRate({ species = RARE })
		local coins = math.floor(rate * Config.CleanCoinSeconds)
		expect(coins > 0).toBe(true)
		expect(h.ctx.Wallet.balanceOf(session)).toBe(before + coins)
		expect(h.notices[player]).toContainEqual({ kind = "guard", event = "outran", coins = coins })
		ServerHarness.run(h, Config.LeaveSeconds + 0.4)
		expect(#Steps.guards(h)).toBe(0)
	end)

	it("neither praises nor pays who was at the gate before she ran", function()
		h = Steps.boot()
		local player, session = Steps.take(h, USER_ID, RARE)
		local before = h.ctx.Wallet.balanceOf(session)
		h.ctx.Movement.teleport(session, CFrame.new(0, 3, -50))
		ServerHarness.step(h, Config.CheckSeconds)

		expect(Steps.guards(h)[1]:GetAttribute("State")).toBe("Leave")
		expect(Steps.told(h, player)).toEqual({ "woke" })
		expect(h.ctx.Wallet.balanceOf(session)).toBe(before)
	end)

	it("does not praise who she caught", function()
		h = Steps.boot()
		local player, session = Steps.take(h, USER_ID, RARE)
		Steps.runUntil(h, "Sit", 20)
		h.ctx.Movement.teleport(session, CFrame.new(0, 3, -50))
		ServerHarness.step(h, Config.CheckSeconds)

		expect(Steps.guards(h)[1]:GetAttribute("State")).toBe("Leave")
		expect(Steps.told(h, player)).toEqual({ "woke" })
	end)
end)

describe("Guards when the trip is over", function()
	it("lets another wake up at once for the next one taken", function()
		h = Steps.boot()
		local player, session = Steps.take(h, USER_ID, RARE)
		h.ctx.Trip.cancel(session)
		ServerHarness.step(h, Config.CheckSeconds)
		Steps.capture(h, session, RARE)

		expect(Steps.told(h, player)).toEqual({ "woke", "woke" })
		expect(#Steps.guards(h)).toBe(1)
		expect(Steps.guards(h)[1]:GetAttribute("State")).toBe("Rise")
	end)

	it("go back to sleep, and go with a player who leaves", function()
		h = Steps.boot()
		local _, session = Steps.take(h, USER_ID, RARE)
		h.ctx.Trip.cancel(session)
		ServerHarness.step(h, Config.CheckSeconds)
		expect(Steps.guards(h)[1]:GetAttribute("State")).toBe("Leave")

		local player = Steps.take(h, USER_ID + 1, RARE)
		h.players:leave(player)
		ServerHarness.run(h, Config.LeaveSeconds + 0.4)
		expect(#Steps.guards(h)).toBe(0)
	end)
end)

describe("Guards at night", function()
	it("when night falls, and does not wake up while it lasts", function()
		h = Steps.boot()
		local _, session = Steps.take(h, USER_ID, RARE)
		h.ctx.Night.jump("Normal")
		h.clock:advance(NightConfig.TrialLeadSeconds + 0.5)
		ServerHarness.step(h, Config.CheckSeconds)
		expect(h.ctx.Night.isAsleep()).toBe(true)
		expect(Steps.guards(h)[1]:GetAttribute("State")).toBe("Leave")
		h.ctx.Trip.cancel(session)
		ServerHarness.run(h, Config.LeaveSeconds + 0.4)

		Steps.take(h, USER_ID + 1, RARE)
		expect(#Steps.guards(h)).toBe(0)
	end)
end)
