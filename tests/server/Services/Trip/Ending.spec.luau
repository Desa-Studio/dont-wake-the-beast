--!strict
-- Tests for Trip/Ending: why a beast woke up, the Speed that comforts whoever lost it, the coins of
-- arriving just in time and the word for a Calm at the last moment (spec 007, J2).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.TripEnd)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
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

local SPECIES = "meadow_common"
local DRAIN = BeastRegistry.get(SPECIES).sleepDrain
local USER = 8000000001
-- Where the beasts of these tests are taken, 400 studs from the row of plots, and where they get to.
local FAR = Vector3.new(0, 3, -400)
local CLOSER = Vector3.new(0, 3, -340)
-- A step a little longer than the check of Trip.
local CYCLE = 0.25

local h: ServerHarness.Harness

local function cycle()
	ServerHarness.step(h, CYCLE)
end

-- The player of `session` captures a new beast beside them.
local function grab(session: Session)
	local position = assert(h.ctx.Movement.positionOf(session), "expected a character")
	local beastId = h.ctx.Beasts.spawn(SPECIES, position + Vector3.new(2, 0, 0))
	assert(
		ServerHarness.act(h, session, "CaptureStart", { beastId = beastId }).ok,
		"expected a capture"
	)
	h.clock:advance(2)
	assert(
		ServerHarness.act(h, session, "CaptureFinish", { beastId = beastId }).ok,
		"expected a capture"
	)
end

local function carry(): (Player, Session)
	local player, session = ServerHarness.enter(h, USER, FAR)
	grab(session)
	return player, session
end

local function meter(session: Session): number
	return SleepRules.meterAt(h.ctx.Trip.metersOf(session)[1], h.clock:now())
end

-- Lets time pass until the bar of `session` has `seconds` left.
local function leave(session: Session, seconds: number)
	h.clock:advance(meter(session) / DRAIN - seconds)
end

local function lose(session: Session)
	leave(session, 0)
	cycle()
end

local function bump(session: Session, kind: TripTypes.Hazard, times: number)
	for _ = 1, times do
		h.ctx.Hazards.Bumped:Fire(session, kind)
	end
end

-- The notices of `kind` the client of `player` got.
local function notices(player: Player, kind: string): { any }
	local found = {}
	for _, notice: any in h.notices[player] or {} do
		if notice.kind == kind then
			table.insert(found, notice)
		end
	end
	return found
end

local function goHome(session: Session)
	local plot = assert(h.ctx.World.plotOf(session), "expected a plot")
	local center = WorldLayout.plot(plot).delivery.center
	h.ctx.Movement.teleport(session, CFrame.new(center.x, 3, center.z))
	cycle()
end

local function fillPen(session: Session)
	local pen = h.ctx.Pen
	while pen.countOf(session) < pen.capacityOf(session) do
		pen.admit(session, { species = SPECIES })
	end
end

-- Sells the beast that waits in the arms of `session` for room in the full pen.
local function sellWaiting(session: Session)
	local args = { index = 0, species = SPECIES }
	assert(ServerHarness.act(h, session, "ResolveFullPen", args).ok, "expected a sale")
end

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Trip, a beast that wakes up", function()
	it("says which hazard took the most, and how many times", function()
		local player, session = carry()
		bump(session, "pothole", 3)
		bump(session, "jump", 1)
		lose(session)
		expect(notices(player, "lost")).toEqual({
			{ kind = "lost", cause = "bumps", count = 3, speed = 0 },
		})
	end)

	it("blames the Speed of a trip without hazards", function()
		local player, session = carry()
		lose(session)
		expect(notices(player, "lost")[1].cause).toBe("speed")
	end)

	it("does not blame a trip for the hazards of the one before", function()
		local player, session = carry()
		bump(session, "ram", 2)
		lose(session)
		grab(session)
		lose(session)
		expect(notices(player, "lost")[2].cause).toBe("speed")
	end)
end)

describe("Trip, the comfort of a loss", function()
	it("gives ten seconds of treadmill for a beast lost on its way home", function()
		local player, session = carry()
		ServerHarness.moveTo(h, player, CLOSER)
		lose(session)
		expect(notices(player, "lost")[1].speed).toBe(50)
		expect(h.ctx.Treadmill.speedOf(session)).toBe(50)
	end)

	it("gives nothing for one lost beside where it slept", function()
		local player, session = carry()
		ServerHarness.moveTo(h, player, FAR + Vector3.new(0, 0, 10))
		lose(session)
		expect(notices(player, "lost")[1].speed).toBe(0)
		expect(h.ctx.Treadmill.speedOf(session)).toBe(0)
	end)

	it("comes once a minute at most", function()
		local player, session = carry()
		ServerHarness.moveTo(h, player, CLOSER)
		lose(session)
		for _, wait in { 0, Config.ComfortAgainSeconds } do
			h.clock:advance(wait)
			ServerHarness.moveTo(h, player, FAR)
			grab(session)
			ServerHarness.moveTo(h, player, CLOSER)
			bump(session, "ram", 5)
			cycle()
		end
		expect(#notices(player, "lost")).toBe(3)
		expect(notices(player, "lost")[2].speed).toBe(0)
		expect(notices(player, "lost")[3].speed).toBe(50)
	end)

	it("comes with no beast that did not wake up: a player who dies gets nothing", function()
		local player, session = carry()
		ServerHarness.moveTo(h, player, CLOSER)
		ServerHarness.die(h, player)
		expect(notices(player, "lost")).toEqual({})
		expect(h.ctx.Treadmill.speedOf(session)).toBe(0)
	end)
end)

describe("Trip, just in time", function()
	it("pays a beast that had seconds left, and says how many", function()
		local player, session = carry()
		leave(session, 2.4)
		goHome(session)
		expect(notices(player, "close")).toEqual({ { kind = "close", seconds = 2, coins = 30 } })
		expect(h.ctx.Wallet.balanceOf(session)).toBe(30)
	end)

	it("pays it too when it had to wait for room in a full pen", function()
		local player, session = carry()
		fillPen(session)
		leave(session, 2.4)
		goHome(session)
		expect(notices(player, "close")).toEqual({})
		sellWaiting(session)
		expect(notices(player, "close")).toEqual({ { kind = "close", seconds = 2, coins = 30 } })
	end)

	it("says nothing of one with time to spare", function()
		local player, session = carry()
		leave(session, 7.5)
		goHome(session)
		expect(notices(player, "close")).toEqual({})
		expect(h.ctx.Wallet.balanceOf(session)).toBe(0)
	end)
end)

describe("Trip, just in time without a risk", function()
	-- The player gets home with time to spare, to a full pen, and jumps there until little is left.
	local function jumpAtHome(): (Player, Session)
		local player, session = carry()
		fillPen(session)
		leave(session, 20)
		goHome(session)
		while meter(session) / DRAIN > Config.CloseSeconds do
			bump(session, "jump", 1)
		end
		expect(meter(session) > 0).toBe(true)
		return player, session
	end

	it("pays nothing for what the player took from the bar at home", function()
		local player, session = jumpAtHome()
		sellWaiting(session)
		expect(notices(player, "close")).toEqual({})
	end)

	it("pays nothing for stepping out of home and back in after that", function()
		local player, session = jumpAtHome()
		ServerHarness.moveTo(h, player, FAR)
		cycle()
		goHome(session)
		expect(meter(session) > 0).toBe(true)
		sellWaiting(session)
		expect(notices(player, "close")).toEqual({})
	end)
end)

describe("Trip, just in time while every beast sleeps deep", function()
	it("pays nothing at night, when no beast wakes up", function()
		local startsAt = NightRules.at(h.clock:now()).startsAt
		ServerHarness.run(h, startsAt - 10 - h.clock:now())
		local player, session = carry()
		bump(session, "ram", 4)
		ServerHarness.run(h, startsAt + 1 - h.clock:now())
		local left = meter(session) / DRAIN
		expect(left > 0 and left < Config.CloseSeconds).toBe(true)
		goHome(session)
		expect(h.ctx.Pen.countOf(session)).toBe(1)
		expect(notices(player, "close")).toEqual({})
	end)

	it("pays nothing while something else holds every bar, as a calmed giant does", function()
		local player, session = carry()
		leave(session, 2.4)
		h.ctx.Trip.hold(session, "giant", true)
		goHome(session)
		expect(h.ctx.Pen.countOf(session)).toBe(1)
		expect(notices(player, "close")).toEqual({})
	end)
end)

describe("Trip, a Calm at the last moment", function()
	local function calmWith(seconds: number): Player
		local player, session = carry()
		leave(session, seconds)
		assert(ServerHarness.act(h, session, "CalmStart", {}).ok, "expected the Calm to start")
		ServerHarness.run(h, 2.4)
		return player
	end

	it("saves the beast, in a word", function()
		expect(notices(calmWith(4), "saved")).toEqual({ { kind = "saved" } })
	end)

	it("is one more Calm when there was time", function()
		expect(notices(calmWith(20), "saved")).toEqual({})
	end)
end)
