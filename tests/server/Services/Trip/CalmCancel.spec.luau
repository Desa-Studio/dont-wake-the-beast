--!strict
-- Tests for Trip, a Calm that does not complete: moving, CalmCancel, a target out of reach or a
-- player who leaves end it without spending, and the bar loses what it would have lost without
-- the Calm (decision D59).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local HelpConfig = require(ReplicatedStorage.Shared.Config.Help)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local MovementConfig = require(ReplicatedStorage.Shared.Config.Movement)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Harness = ServerHarness.Harness
type Session = Context.Session

local SPECIES = "meadow_common"
local DRAIN = BeastRegistry.get(SPECIES).sleepDrain
-- Where the players stand, far from every plot: each one 6 studs further along x.
local MEADOW = Vector3.new(0, 3, -200)
local SPACING = 6
-- A step a little longer than the check of Trip (0.2 s), so that it always runs one.
local CYCLE_SECONDS = 0.25
-- One frame of the harness, shorter than the check of Trip.
local FRAME_SECONDS = 1 / 60

-- The users of the tests: A and B stand 6 studs apart.
local A = 8000000001
local B = 8000000002

local h: Harness

-- Where the player `userId` enters.
local function spotOf(userId: number): Vector3
	return MEADOW + Vector3.new((userId % 10) * SPACING, 0, 0)
end

-- The player `userId` enters next to a new beast and captures it.
local function carry(harness: Harness, userId: number): (Player, Session, string)
	local player, session = ServerHarness.enter(harness, userId, spotOf(userId))
	local beastId = harness.ctx.Beasts.spawn(SPECIES, spotOf(userId) + Vector3.new(0, 0, 2))
	local args = { beastId = beastId }
	assert(ServerHarness.act(harness, session, "CaptureStart", args).ok, "expected a capture")
	harness.clock:advance(2)
	assert(ServerHarness.act(harness, session, "CaptureFinish", args).ok, "expected a capture")
	return player, session, beastId
end

-- The first bar the player of `session` carries, at the harness's time.
local function meter(session: Session): number
	return SleepRules.meterAt(h.ctx.Trip.metersOf(session)[1], h.clock:now())
end

-- How fast the first bar of `session` falls now.
local function rateOf(session: Session): number
	return h.ctx.Trip.metersOf(session)[1].rate
end

-- Runs the harness until the lowest bar of `session` is `value`.
local function barAt(harness: Harness, session: Session, value: number)
	ServerHarness.run(harness, (meter(session) - value) / rateOf(session))
end

local function calm(session: Session, target: number?): Context.ActionResult
	return ServerHarness.act(h, session, "CalmStart", { targetUserId = target })
end

local function cycle()
	ServerHarness.step(h, CYCLE_SECONDS)
end

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Trip Calm asked for again while it goes on", function()
	it("five presses in a second change nothing: it ends when it had to", function()
		local _, session = carry(h, A)
		barAt(h, session, 50)
		expect(calm(session).ok).toBe(true)
		for _ = 1, 4 do
			ServerHarness.run(h, 0.2)
			expect(calm(session).ok).toBe(false)
		end
		ServerHarness.run(h, TripConfig.CalmSeconds - 0.8 + 0.3)
		expect(h.ctx.Trip.calmChargesOf(session)).toBe(1)
	end)
end)

describe("Trip Calm cancelled", function()
	it("moving before 2 s cancels Calm and keeps the charge (E04)", function()
		local player, session = carry(h, A)
		barAt(h, session, 20)
		local from = h.clock:now()
		calm(session)
		ServerHarness.run(h, 1)
		ServerHarness.moveTo(h, player, spotOf(A) + Vector3.new(2, 0, 0))
		cycle()
		ServerHarness.step(h, CYCLE_SECONDS)
		expect(h.ctx.Trip.calmChargesOf(session)).toBe(2)
		expect(ServerHarness.lastState(h, player, "calm")).toBeNil()
		expect(meter(session)).toBeCloseTo(20 - DRAIN * (h.clock:now() - from))
		expect(rateOf(session)).toBe(DRAIN)
	end)

	it("CalmCancel stops a Calm in progress without spending", function()
		local _, session = carry(h, A)
		barAt(h, session, 50)
		calm(session)
		ServerHarness.run(h, 0.5)
		expect(ServerHarness.act(h, session, "CalmCancel", {}).ok).toBe(true)
		ServerHarness.run(h, 3)
		expect(h.ctx.Trip.calmChargesOf(session)).toBe(2)
		expect(rateOf(session)).toBe(DRAIN)
	end)

	it("leaving the tolerance and coming back between two checks cancels Calm", function()
		local player, session = carry(h, A)
		barAt(h, session, 50)
		calm(session)
		cycle()
		ServerHarness.moveTo(h, player, spotOf(A) + Vector3.new(2, 0, 0))
		ServerHarness.step(h, FRAME_SECONDS)
		ServerHarness.moveTo(h, player, spotOf(A))
		ServerHarness.run(h, 3)
		expect(h.ctx.Trip.calmChargesOf(session)).toBe(2)
	end)
end)

-- Slides `player` from their spot along x for `studs`, one frame at a time, slower and slower, as a
-- character that let go of the stick.
local function slide(player: Player, studs: number)
	local gone = 0
	local frame = 0
	while studs - gone > 0.01 do
		frame += 1
		-- Every fourth frame the engine has not moved them yet: that is no stop.
		gone += if frame % 4 == 0 then 0 else (studs - gone) * 0.15
		ServerHarness.moveTo(h, player, spotOf(A) + Vector3.new(gone, 0, 0))
		ServerHarness.step(h, FRAME_SECONDS)
	end
end

describe("Trip Calm asked for while still sliding", function()
	it("begins once the player stops, and then takes all of its time", function()
		local player, session = carry(h, A)
		barAt(h, session, 40)
		ServerHarness.moveTo(h, player, spotOf(A) + Vector3.new(-0.7, 0, 0))
		ServerHarness.step(h, FRAME_SECONDS)
		ServerHarness.moveTo(h, player, spotOf(A))
		ServerHarness.step(h, FRAME_SECONDS)

		expect(calm(session).ok).toBe(true)
		-- Until they stop the bar falls: nobody is calmed on the move.
		expect(rateOf(session)).toBe(DRAIN)
		expect(ServerHarness.lastState(h, player, "calm")).toBeNil()
		slide(player, 10)
		expect(rateOf(session)).toBe(0)
		ServerHarness.run(h, 1.5)
		expect(h.ctx.Trip.calmChargesOf(session)).toBe(2)
		ServerHarness.run(h, 1)
		expect(h.ctx.Trip.calmChargesOf(session)).toBe(1)
	end)
end)

-- The two run along x, the helper 6 studs behind, `studs` a second; the helper asks for it and takes
-- `seconds` to slide to a stop, slower and slower, while the other one goes on until the helper stands.
-- `walks` is the speed the server knows of the one who carries.
local function chase(studs: number, seconds: number, walks: number): (Session, Context.ActionResult)
	local targetPlayer, target = carry(h, A)
	local helperPlayer, helper = ServerHarness.enter(h, B, spotOf(A) - Vector3.new(6, 0, 0))
	barAt(h, target, 40)
	local ahead, behind = 0, -6
	local function run(share: number)
		h.ctx.Movement.setWalkFactor(target, walks / MovementConfig.BaseWalkSpeed)
		ahead += studs * FRAME_SECONDS
		behind += studs * share * FRAME_SECONDS
		ServerHarness.moveTo(h, targetPlayer, spotOf(A) + Vector3.new(ahead, 0, 0))
		ServerHarness.moveTo(h, helperPlayer, spotOf(A) + Vector3.new(behind, 0, 0))
		ServerHarness.step(h, FRAME_SECONDS)
	end
	for _ = 1, 10 do
		run(1)
	end
	local answer = calm(helper, A)
	local frames = math.ceil(seconds / FRAME_SECONDS)
	for frame = 1, frames + math.ceil(TripConfig.CalmRestSeconds / FRAME_SECONDS) + 1 do
		run(math.max(0, 1 - frame / frames))
	end
	return target, answer
end

describe("Trip Calm for another player, asked for while running after them", function()
	it("begins though the other one got farther than 8 studs meanwhile", function()
		local target, answer = chase(14, 0.3, 14)
		expect(answer.ok).toBe(true)
		ServerHarness.run(h, 0.5)
		expect(rateOf(target)).toBe(0)
		ServerHarness.run(h, 1.8)
		expect(meter(target) > 40).toBe(true)
	end)

	it("begins with who runs at 35 studs a second, and goes on though they stop later", function()
		local target, answer = chase(35, 0.6, 35)
		expect(answer.ok).toBe(true)
		ServerHarness.run(h, 2.3)
		expect(meter(target) > 40).toBe(true)
	end)

	it("does not begin once they are farther than where a help goes on", function()
		local target, answer = chase(40, 0.9, 14)
		expect(answer.ok).toBe(true)
		ServerHarness.run(h, 0.5)
		expect(rateOf(target)).toBe(DRAIN)
		ServerHarness.run(h, 1.8)
		expect(meter(target) < 40).toBe(true)
	end)
end)

describe("Trip Calm asked for by who does not stop", function()
	it("never begins for who keeps going", function()
		local player, session = carry(h, A)
		barAt(h, session, 60)
		local from = h.clock:now()
		ServerHarness.moveTo(h, player, spotOf(A) + Vector3.new(-0.7, 0, 0))
		ServerHarness.step(h, FRAME_SECONDS)
		for step = 0, 120 do
			ServerHarness.moveTo(h, player, spotOf(A) + Vector3.new(step * 0.27, 0, 0))
			ServerHarness.step(h, FRAME_SECONDS)
			if step == 0 then
				expect(calm(session).ok).toBe(true)
			end
		end
		-- Long after they asked, they stop: it is late for that Calm.
		ServerHarness.run(h, 3)
		expect(h.ctx.Trip.calmChargesOf(session)).toBe(2)
		expect(meter(session)).toBeCloseTo(60 - DRAIN * (h.clock:now() - from), 1)
	end)

	it("is forgotten when the player dies before they stop", function()
		local player, session = carry(h, A)
		barAt(h, session, 60)
		ServerHarness.moveTo(h, player, spotOf(A) + Vector3.new(-0.7, 0, 0))
		ServerHarness.step(h, FRAME_SECONDS)
		expect(calm(session).ok).toBe(true)
		ServerHarness.die(h, player)
		task.wait()
		ServerHarness.run(h, 3)
		expect(h.ctx.Trip.calmChargesOf(session)).toBe(2)
		expect(ServerHarness.lastState(h, player, "calm")).toBeNil()
	end)

	it("is called off by CalmCancel, and by a second one is not asked for twice", function()
		local player, session = carry(h, A)
		barAt(h, session, 60)
		ServerHarness.moveTo(h, player, spotOf(A) + Vector3.new(-0.7, 0, 0))
		ServerHarness.step(h, FRAME_SECONDS)
		expect(calm(session).ok).toBe(true)
		local again = calm(session)
		expect(again).toEqual({ ok = false, code = "busy" })
		ServerHarness.act(h, session, "CalmCancel", {})
		ServerHarness.run(h, 3)
		expect(h.ctx.Trip.calmChargesOf(session)).toBe(2)
	end)
end)

describe("Trip Calm cancelled gives back the drain (D59)", function()
	it("a cancelled Calm leaves the bar where it would have been without it", function()
		local _, session = carry(h, A)
		barAt(h, session, 50)
		local from = h.clock:now()
		calm(session)
		ServerHarness.run(h, 1.7)
		ServerHarness.act(h, session, "CalmCancel", {})
		expect(meter(session)).toBeCloseTo(50 - DRAIN * (h.clock:now() - from))
	end)

	it("restarting Calm over and over gains nothing over 6 s", function()
		local _, session = carry(h, A)
		barAt(h, session, 50)
		local from = h.clock:now()
		for _ = 1, 4 do
			expect(calm(session).ok).toBe(true)
			ServerHarness.run(h, 1.5)
			ServerHarness.act(h, session, "CalmCancel", {})
		end
		expect(meter(session)).toBeCloseTo(50 - DRAIN * (h.clock:now() - from))
	end)

	it("a cancel that empties the bar lets the beast get away once", function()
		local _, session, id = carry(h, A)
		local escaped = {}
		h.ctx.Trip.BeastEscaped:Connect(function(_session: Session, beastId: string)
			table.insert(escaped, beastId)
		end)
		barAt(h, session, 2)
		calm(session)
		ServerHarness.run(h, 1.5)
		ServerHarness.act(h, session, "CalmCancel", {})
		cycle()
		cycle()
		expect(escaped).toEqual({ id })
	end)
end)

describe("Trip Calm when someone goes", function()
	it("a target who leaves cancels the help and the helper keeps the charge", function()
		local targetPlayer, target = carry(h, A)
		local helperPlayer, helper = ServerHarness.enter(h, B, spotOf(B))
		barAt(h, target, 40)
		expect(calm(helper, A).ok).toBe(true)
		ServerHarness.run(h, 1)
		h.players:leave(targetPlayer)
		expect(calm(helper)).toEqual({ ok = false, code = "nothing_to_calm" })
		ServerHarness.run(h, 3)
		expect(h.ctx.Trip.calmChargesOf(helper)).toBe(2)
		expect(ServerHarness.lastState(h, helperPlayer, "calm")).toBeNil()
	end)

	it("a helper who walks away cancels the help and the target's bar falls again", function()
		local _, target = carry(h, A)
		local helperPlayer, helper = ServerHarness.enter(h, B, spotOf(B))
		barAt(h, target, 40)
		expect(calm(helper, A).ok).toBe(true)
		ServerHarness.run(h, 1)
		ServerHarness.moveTo(h, helperPlayer, spotOf(B) + Vector3.new(10, 0, 0))
		ServerHarness.run(h, 3)
		expect(h.ctx.Trip.calmChargesOf(helper)).toBe(2)
		expect({ rateOf(target), meter(target) < 40 }).toEqual({ DRAIN, true })
	end)

	it("a target who walks farther than 20 studs cancels the help", function()
		local targetPlayer, target = carry(h, A)
		local _, helper = ServerHarness.enter(h, B, spotOf(B))
		barAt(h, target, 40)
		expect(calm(helper, A).ok).toBe(true)
		ServerHarness.run(h, 1)
		ServerHarness.moveTo(h, targetPlayer, spotOf(A) - Vector3.new(HelpConfig.KeepStuds, 0, 0))
		ServerHarness.run(h, 3)
		expect(h.ctx.Trip.calmChargesOf(helper)).toBe(2)
		expect({ rateOf(target), meter(target) < 40 }).toEqual({ DRAIN, true })
	end)
end)

describe("Trip Calm when the one calming goes", function()
	it("a player who leaves while calming spends nothing", function()
		local _, target = carry(h, A)
		local helperPlayer, helper = ServerHarness.enter(h, B, spotOf(B))
		barAt(h, target, 40)
		expect(calm(helper, A).ok).toBe(true)
		ServerHarness.run(h, 1)
		local set = jest.spyOn(h.ctx.PlayerStateSync, "set")
		h.players:leave(helperPlayer)
		ServerHarness.run(h, 3)
		expect(set).never.toHaveBeenCalledWith(helper, "calmCharges", 1)
		expect({ rateOf(target), meter(target) < 40 }).toEqual({ DRAIN, true })
	end)

	it(
		"a helper who leaves halfway through a Calm spends nothing and the bar falls again",
		function()
			local _, target = carry(h, A)
			local helperPlayer, helper = ServerHarness.enter(h, B, spotOf(B))
			barAt(h, target, 40)
			local from = h.clock:now()
			expect(calm(helper, A).ok).toBe(true)
			ServerHarness.run(h, 1)

			h.players:leave(helperPlayer)
			ServerHarness.run(h, 1)

			expect(meter(target)).toBeCloseTo(40 - DRAIN * (h.clock:now() - from))
			expect(rateOf(target)).toBe(DRAIN)
			expect(calm(target).ok).toBe(true)
		end
	)

	it("refuses a Calm from a dead player", function()
		local _, target = carry(h, A)
		local helperPlayer, helper = ServerHarness.enter(h, B, spotOf(B))
		barAt(h, target, 40)

		ServerHarness.die(h, helperPlayer)

		expect(calm(helper, A)).toEqual({ ok = false, code = "not_available" })
		expect(rateOf(target)).toBe(DRAIN)
	end)
end)
