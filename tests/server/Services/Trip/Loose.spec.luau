--!strict
-- Tests for Trip, loose beasts: what a player loses another one may catch, never the one who lost
-- it; the server gives it to the first valid capture; and dying leaves the cargo loose.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Trip)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type ActionResult = Context.ActionResult
type Harness = ServerHarness.Harness
type Session = Context.Session

local SPECIES = "meadow_common"
-- Where the players stand, far from every plot: each one 30 studs further along x.
local MEADOW = Vector3.new(0, 3, -200)
local SPACING = 30
-- A step a little longer than the check of Trip (0.2 s), so that it always runs one.
local CYCLE_SECONDS = 0.25
-- Far more checks than a Common needs to wake up from a full bar.
local MAX_CYCLES = 400
local A, B, C, D = 8000000001, 8000000002, 8000000003, 8000000004

-- What an action that went through answers, and one refused with `code`.
local OK = table.freeze({ ok = true, value = true })
local function refused(code: string): ActionResult
	return { ok = false, code = code }
end

local h: Harness

local function spotOf(userId: number): Vector3
	return MEADOW + Vector3.new((userId % 10) * SPACING, 0, 0)
end

local function act(session: Session, name: string, beastId: string): ActionResult
	return ServerHarness.act(h, session, name, { beastId = beastId })
end

-- The player `userId` enters next to a new beast and captures it.
local function carry(harness: Harness, userId: number): (Player, Session, string)
	local player, session = ServerHarness.enter(harness, userId, spotOf(userId))
	local beastId = harness.ctx.Beasts.spawn(SPECIES, spotOf(userId) + Vector3.new(0, 0, 2))
	assert(act(session, "CaptureStart", beastId).ok, "expected a capture")
	harness.clock:advance(Config.CaptureHoldSeconds)
	assert(act(session, "CaptureFinish", beastId).ok, "expected a capture")
	return player, session, beastId
end

local function meter(session: Session): number
	return SleepRules.meterAt(h.ctx.Trip.metersOf(session)[1], h.clock:now())
end

-- Runs the harness until the lowest bar of `session` is `value`.
local function barAt(harness: Harness, session: Session, value: number)
	ServerHarness.run(
		harness,
		(meter(session) - value) / harness.ctx.Trip.metersOf(session)[1].rate
	)
end

-- The player `userId` carries a Common until it wakes up and gets away; the harness stops at the
-- frame of the escape.
local function loseIt(harness: Harness, userId: number): (Session, string)
	local _, session, beastId = carry(harness, userId)
	for _ = 1, MAX_CYCLES do
		if #harness.ctx.Trip.cargoOf(session) == 0 then
			break
		end
		ServerHarness.step(harness, CYCLE_SECONDS)
	end
	return session, beastId
end

-- The player `userId` enters 4 studs from where the player of `near` stands.
local function joinNear(userId: number, near: Session): (Player, Session)
	local at = assert(h.ctx.Movement.positionOf(near), "expected a character")
	return ServerHarness.enter(h, userId, at + Vector3.new(4, 0, 0))
end

-- The player `userId` enters next to the player of `near` and starts capturing `beastId`.
local function startNear(userId: number, near: Session, beastId: string): Session
	local _, session = joinNear(userId, near)
	assert(act(session, "CaptureStart", beastId).ok, "expected the capture to start")
	return session
end

-- The players of `a` and `b` finish capturing `beastId` in the same instant, in that order.
local function finishBoth(
	_harness: Harness,
	a: Session,
	b: Session,
	beastId: string
): (ActionResult, ActionResult)
	return act(a, "CaptureFinish", beastId), act(b, "CaptureFinish", beastId)
end

local function stateOf(beastId: string): string?
	local record = h.ctx.Beasts.get(beastId)
	return record and record.state
end

-- How many beasts all the pens of the server hold.
local function penned(): number
	local count = 0
	for _, session in h.ctx.PlayerSession.all() do
		count += #assert(session.profile, "expected a profile").beasts
	end
	return count
end

local function deliveryOf(session: Session): Vector3
	local center = WorldLayout.plot(assert(h.ctx.World.plotOf(session), "a plot")).delivery.center
	return Vector3.new(center.x, 3, center.z)
end

-- Puts the character of `player` in a folder of the Workspace, free to move, and returns its
-- Humanoid: one with an anchored root does not take the Dead state.
local function standInWorkspace(player: Player): Humanoid
	local character = assert(player.Character, "expected a character")
	assert(character.PrimaryPart, "expected a root part").Anchored = false
	h.root.Parent = Workspace
	character.Parent = h.root
	return assert(character:FindFirstChildOfClass("Humanoid"), "expected a Humanoid")
end

-- Kills `humanoid` as a fall or a hit does. The place the tests run in does not step the state
-- machine of a Humanoid, so it is told to die as well as given no health.
local function kill(humanoid: Humanoid)
	humanoid.Health = 0
	humanoid:ChangeState(Enum.HumanoidStateType.Dead)
	task.wait()
end

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Trip loose beast", function()
	it(
		"a Common that wakes in the arms is loose for 10 s; another player catches it with a 1.5 s hold at Sleep 50 and delivers it (E05)",
		function()
			local a, beastId = loseIt(h, A)
			local playerB, b = joinNear(B, a)
			expect(act(b, "CaptureStart", beastId).ok).toBe(true)
			h.clock:advance(Config.LooseHoldSeconds)
			expect({ act(b, "CaptureFinish", beastId).ok, meter(b) }).toEqual({ true, 50 })
			ServerHarness.moveTo(h, playerB, deliveryOf(b))
			ServerHarness.step(h, CYCLE_SECONDS)
			expect({ stateOf(beastId), #h.ctx.Trip.cargoOf(a), penned() }).toEqual({
				"Penned",
				0,
				1,
			})
			expect(#assert(b.profile, "expected a profile").beasts).toBe(1)
		end
	)

	it("refuses the loose beast to the player who lost it with lost_it (E05)", function()
		local a, beastId = loseIt(h, A)
		expect(act(a, "CaptureStart", beastId)).toEqual({ ok = false, code = "lost_it" })
	end)

	it("a capture whose beast changed state since it started is dropped", function()
		local _, a = ServerHarness.enter(h, A, spotOf(A))
		local beastId = h.ctx.Beasts.spawn(SPECIES, spotOf(A) + Vector3.new(2, 0, 0))
		act(a, "CaptureStart", beastId)
		local b = startNear(B, a, beastId)
		h.clock:advance(Config.CaptureHoldSeconds)
		act(b, "CaptureFinish", beastId)
		kill(standInWorkspace(b.player))
		expect(act(a, "CaptureFinish", beastId)).toEqual(refused("no_capture"))
	end)
end)

describe("Trip loose beast race", function()
	it(
		"two players finishing the same loose beast at once: one gets it, the other a refusal, and it exists once (E06)",
		function()
			local a, beastId = loseIt(h, A)
			local b, c = startNear(B, a, beastId), startNear(C, a, beastId)
			h.clock:advance(Config.LooseHoldSeconds)
			expect({ finishBoth(h, b, c, beastId) }).toEqual({ OK, refused("not_available") })
			local cargo = h.ctx.Trip.cargoOf
			expect({ cargo(b), cargo(c), penned() }).toEqual({ { beastId }, {}, 0 })
		end
	)

	it(
		"a capture finishing in the instant the loose beast expires leaves it in one state",
		function()
			local a, first = loseIt(h, A)
			local b = startNear(B, a, first)
			h.clock:advance(Config.LooseSeconds)
			expect({ act(b, "CaptureFinish", first), stateOf(first) }).toEqual({ OK, "Carried" })
			local c, second = loseIt(h, C)
			local d = startNear(D, c, second)
			ServerHarness.step(h, Config.LooseSeconds)
			local late = act(d, "CaptureFinish", second)
			expect({ late, stateOf(second) }).toEqual({ refused("not_available"), "Gone" })
		end
	)

	it("a second player's start does not interrupt a capture in progress", function()
		local _, a = ServerHarness.enter(h, A, spotOf(A))
		local beastId = h.ctx.Beasts.spawn(SPECIES, spotOf(A) + Vector3.new(2, 0, 0))
		act(a, "CaptureStart", beastId)
		local b = startNear(B, a, beastId)
		h.clock:advance(Config.CaptureHoldSeconds)
		expect({ finishBoth(h, a, b, beastId) }).toEqual({ OK, refused("not_available") })
	end)

	it("a CaptureStart on another beast replaces the player's own capture in progress", function()
		local _, a = ServerHarness.enter(h, A, spotOf(A))
		local one = h.ctx.Beasts.spawn(SPECIES, spotOf(A) + Vector3.new(2, 0, 0))
		local two = h.ctx.Beasts.spawn(SPECIES, spotOf(A) + Vector3.new(-2, 0, 0))
		act(a, "CaptureStart", one)
		act(a, "CaptureStart", two)
		h.clock:advance(Config.CaptureHoldSeconds)
		local results = { act(a, "CaptureFinish", one), act(a, "CaptureFinish", two) }
		expect(results).toEqual({ refused("no_capture"), OK })
	end)
end)

describe("Trip loose beast death", function()
	it("dying with cargo leaves it loose and asleep where the player died", function()
		local player, session, beastId = carry(h, A)
		local humanoid = standInWorkspace(player)
		ServerHarness.moveTo(h, player, spotOf(A) + Vector3.new(10, 0, 5))
		kill(humanoid)
		local record = assert(h.ctx.Beasts.get(beastId), "expected the beast")
		expect({ record.state, record.awake, #h.ctx.Trip.cargoOf(session) }).toEqual({
			"Loose",
			false,
			0,
		})
		expect(record.position).toEqual(Vector3.new(spotOf(A).X + 10, 1, spotOf(A).Z + 5))
	end)

	it("dying while calming cancels the Calm and keeps the charge", function()
		local _, a = carry(h, A)
		barAt(h, a, 50)
		local helper, b = joinNear(B, a)
		local humanoid = standInWorkspace(helper)
		expect(ServerHarness.act(h, b, "CalmStart", { targetUserId = A }).ok).toBe(true)
		kill(humanoid)
		ServerHarness.run(h, Config.CalmSeconds + 1)
		expect({ h.ctx.Trip.calmChargesOf(b), meter(a) < 50 }).toEqual({ Config.CalmCharges, true })
	end)

	it("the player being calmed dies: the Calm ends and the helper keeps the charge", function()
		local player, a = carry(h, A)
		barAt(h, a, 50)
		local _, b = joinNear(B, a)
		expect(ServerHarness.act(h, b, "CalmStart", { targetUserId = A }).ok).toBe(true)
		kill(standInWorkspace(player))
		ServerHarness.run(h, Config.CalmSeconds + 1)
		expect(h.ctx.Trip.calmChargesOf(b)).toBe(Config.CalmCharges)
	end)

	it("a dead player cannot capture until a new character arrives", function()
		local player, a = ServerHarness.enter(h, A, spotOf(A))
		local beastId = h.ctx.Beasts.spawn(SPECIES, spotOf(A) + Vector3.new(2, 0, 0))
		kill(standInWorkspace(player))
		expect(act(a, "CaptureStart", beastId)).toEqual(refused("not_available"))
		h.players:spawn(player)
		ServerHarness.moveTo(h, player, spotOf(A))
		expect(act(a, "CaptureStart", beastId)).toEqual(OK)
	end)
end)
