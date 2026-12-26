--!strict
-- Tests for the mothers of the beasts that a goal lays for a player (spec 015): they come always, the kind one takes
-- nothing, and the first one waits for who stands there reading.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Guards)
local GoalsConfig = require(ReplicatedStorage.Shared.Config.Goals)
local NightConfig = require(ReplicatedStorage.Shared.Config.Night)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local Steps = require(ReplicatedStorage.Tests.server.Services.GuardSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local USER_ID = 8000000011
local EPIC = "meadow_epic"
-- So few that none comes by chance.
local HARDLY_EVER = 0.001

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- Has the night fall in `left` seconds; 0 for now.
local function night(left: number)
	h.ctx.Night.jump("Normal")
	h.clock:advance(NightConfig.TrialLeadSeconds + 0.5 - left)
	expect(h.ctx.Night.isAsleep()).toBe(left == 0)
end

-- A player who `met` a mother before, or not, takes the Epic laid for them whose mother is `mother`.
local function take(mother: Beast.Mother?, met: boolean, nightIn: number?): (Player, Session)
	h = Steps.boot(HARDLY_EVER)
	if nightIn then
		night(nightIn)
	end
	local player, session = ServerHarness.enter(h, USER_ID, Steps.MEADOW)
	h.ctx.Treadmill.addSpeed(session, 1800)
	assert(session.profile, "expected a profile").metMom = if met then true else nil
	local id = h.ctx.Beasts.layFor(USER_ID, EPIC, Steps.MEADOW, { mother = mother })
	ServerHarness.act(h, session, "CaptureStart", { beastId = id })
	h.clock:advance(TripConfig.CaptureHoldSeconds)
	ServerHarness.act(h, session, "CaptureFinish", { beastId = id })
	expect(h.ctx.Trip.countOf(session)).toBe(1)
	return player, session
end

local function walk(session: Session, z: number)
	h.ctx.Movement.teleport(session, CFrame.new(0, 3, z))
end

describe("The mother of a beast laid for a player", function()
	it("stays asleep when the goal does not ask for her", function()
		local player = take(nil, true)
		expect(#Steps.guards(h)).toBe(0)
		expect(Steps.told(h, player)).toEqual({})
	end)

	it("comes always, and says what to do to who may not know", function()
		local player = take("Kind", true)
		expect(#Steps.guards(h)).toBe(1)
		expect(Steps.told(h, player)).toEqual({ "first" })
	end)

	it("is kind also to who met another one: her bite takes nothing", function()
		local _, session = take("Kind", true)
		local bar = h.ctx.Trip.metersOf(session)[1]
		Steps.runUntil(h, "Leave", 25)
		expect(Steps.sleepOf(h, session)).toBeCloseTo(SleepRules.meterAt(bar, h.clock:now()), 4)
	end)

	it("bites for real the last time, and never wakes the beast by that", function()
		local player, session = take("Real", true)
		expect(Steps.told(h, player)).toEqual({ "woke" })
		local bar = h.ctx.Trip.metersOf(session)[1]
		Steps.runUntil(h, "Sit", 25)
		local without = SleepRules.meterAt(bar, h.clock:now())
		expect(Steps.sleepOf(h, session)).toBeLessThan(without)
		expect(Steps.sleepOf(h, session)).toBeGreaterThanOrEqual(
			math.min(without, TripConfig.ProtectedSleep)
		)
	end)

	it("is kind the first time ever, whichever goal she is of", function()
		local player = take("Real", false)
		expect(Steps.told(h, player)).toEqual({ "first" })
	end)
end)

describe("The mother of a goal and who stands there", function()
	it("stands there while they read, and runs once they go", function()
		local _, session = take("Kind", false)
		ServerHarness.run(h, Config.RiseSeconds + 1)
		expect(Steps.guards(h)[1]:GetAttribute("State")).toBe("Rise")
		walk(session, Steps.MEADOW.Z + 20)
		ServerHarness.run(h, 2 * Config.CheckSeconds + 0.1)
		expect(Steps.guards(h)[1]:GetAttribute("State")).toBe("Run")
	end)

	it("has the last one, who bites, wait for them as well", function()
		local player, session = take("Real", true)
		ServerHarness.run(h, 2.2)
		expect(Steps.guards(h)[1]:GetAttribute("State")).toBe("Rise")
		expect(h.notices[player]).never.toContainEqual({ kind = "bump", hazard = "guard" })
		walk(session, Steps.MEADOW.Z + 20)
		ServerHarness.run(h, 2 * Config.CheckSeconds + 0.1)
		expect(Steps.guards(h)[1]:GetAttribute("State")).toBe("Run")
	end)

	it("does not stand there for ever", function()
		take("Kind", false)
		Steps.runUntil(h, "Run", Config.RiseSeconds + Config.WaitSeconds + 0.5)
		expect(Steps.guards(h)[1]:GetAttribute("State")).toBe("Run")
	end)
end)

describe("The mother of a goal at night", function()
	it(
		"gets up all the same when the goal says so, and the beast does not wake up by her",
		function()
			local player, session = take("Real", true, 0)
			expect(#Steps.guards(h)).toBe(1)
			expect(Steps.told(h, player)).toEqual({ "woke" })
			Steps.runUntil(h, "Sit", 10)
			expect(Steps.guards(h)[1]:GetAttribute("State")).toBe("Sit")
			expect(Steps.sleepOf(h, session)).toBeGreaterThanOrEqual(TripConfig.ProtectedSleep)
		end
	)

	it("goes on when the night falls on them", function()
		local _, session = take("Real", true, 6)
		walk(session, Steps.MEADOW.Z + 30)
		Steps.runUntil(h, "Run", 5)
		walk(session, Steps.MEADOW.Z + 200)
		while not h.ctx.Night.isAsleep() do
			ServerHarness.step(h, Config.CheckSeconds)
		end
		ServerHarness.step(h, Config.CheckSeconds)
		expect(Steps.guards(h)[1]:GetAttribute("State")).toBe("Run")
	end)

	it("sleeps on when nothing promised her", function()
		take("Kind", true, 0)
		expect(#Steps.guards(h)).toBe(0)
	end)
end)

describe("Who runs away from the mother of a goal", function()
	-- The player of `session` is past the gate as soon as she runs, well before Config.CleanSeconds.
	local function dash(session: Session)
		walk(session, Steps.MEADOW.Z + 30)
		Steps.runUntil(h, "Run", 5)
		ServerHarness.step(h, Config.CheckSeconds)
		walk(session, -50)
		ServerHarness.step(h, Config.CheckSeconds)
	end

	it("is praised and paid the faster they are, too", function()
		for _, mother in { "Kind", "Real" } :: { Beast.Mother } do
			local player, session = take(mother, true)
			local coins = h.ctx.Wallet.balanceOf(session)
			dash(session)
			expect({ mother, Steps.told(h, player)[2] }).toEqual({ mother, "outran" })
			expect(h.ctx.Wallet.balanceOf(session)).toBeGreaterThan(coins)
			ServerHarness.destroy(h)
			jest.resetModules()
		end
		h = Steps.boot(HARDLY_EVER)
	end)

	it("is praised even when they are gone before she runs", function()
		local player, session = take("Real", true)
		walk(session, -50)
		ServerHarness.step(h, Config.CheckSeconds)
		expect(Steps.guards(h)[1]:GetAttribute("State")).toBe("Leave")
		expect(Steps.told(h, player)).toEqual({ "woke", "outran" })
	end)

	it("is not once she caught them", function()
		local player, session = take("Real", true)
		Steps.runUntil(h, "Sit", 25)
		walk(session, -50)
		ServerHarness.step(h, Config.CheckSeconds)
		expect(Steps.told(h, player)).toEqual({ "woke" })
	end)
end)

describe("The goals with a mother", function()
	it("are two: a kind one and, for the end, one that bites", function()
		local mothers = {}
		for _, goal in GoalsConfig.Big do
			local lay = goal.Lay
			if lay and lay.Mother then
				table.insert(mothers, `{goal.Id} {lay.Mother}`)
				-- Nearer, she would be at the gate before she gets to run.
				expect(lay.Along).toBeGreaterThanOrEqual(0.3)
			end
		end
		expect(mothers).toEqual({ "epic8 Kind", "epic12 Real" })
	end)
end)
