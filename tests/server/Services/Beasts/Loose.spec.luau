--!strict
-- Tests for Beasts, loose beasts and Sprint: a loose beast lasts 10 s, an awake one runs, and a
-- sleeping beast notices whoever sprints near it, only that player, for 10 s.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Trip)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local SPECIES = "meadow_common"
-- On the plaza, away from the beasts of Meadow, the potholes and every plot.
local PLAZA = Vector3.new(0, 3, -40)
-- A step a little longer than the check of Beasts (0.2 s), so that it always runs one.
local CYCLE_SECONDS = 0.25
local A = 8000000001
local B = 8000000002

local h: ServerHarness.Harness

-- A beast that somebody (`A`) was carrying and let go at `at`, awake or not.
local function dropped(at: Vector3, awake: boolean): string
	local id = h.ctx.Beasts.spawn(SPECIES, at)
	h.ctx.Beasts.apply(id, "Captured")
	h.ctx.Beasts.release(id, at, A, if awake then {} else nil)
	return id
end

local function stateOf(id: string): string?
	local record = h.ctx.Beasts.get(id)
	return record and record.state
end

local function positionOf(id: string): Vector3
	return assert(h.ctx.Beasts.get(id), "expected the beast").position
end

local function start(session: Session, beastId: string): Context.ActionResult
	return ServerHarness.act(h, session, "CaptureStart", { beastId = beastId })
end

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot({ world = true })
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Beasts loose", function()
	it("a loose beast disappears 10 s after it escaped", function()
		local id = dropped(PLAZA, false)
		ServerHarness.run(h, 9.9)
		expect(stateOf(id)).toBe("Loose")
		ServerHarness.run(h, 0.2)
		expect(stateOf(id)).toBe("Gone")
	end)

	it("an asleep loose beast stays where it fell and an awake one runs", function()
		local asleep = dropped(PLAZA, false)
		local awake = dropped(PLAZA + Vector3.new(20, 0, 0), true)
		ServerHarness.run(h, Config.LooseRiseSeconds + 1)
		expect(positionOf(asleep)).toEqual(Vector3.new(PLAZA.X, 1, PLAZA.Z))
		local ran = (positionOf(awake) - Vector3.new(PLAZA.X + 20, 1, PLAZA.Z)).Magnitude
		expect(ran > 7.5 and ran <= 10.01).toBe(true)
	end)
end)

describe("Beasts loose and running", function()
	it("an awake loose beast gets up where it fell before it runs", function()
		local id = dropped(PLAZA, true)
		ServerHarness.run(h, Config.LooseRiseSeconds - 0.05)
		expect(positionOf(id)).toEqual(Vector3.new(PLAZA.X, 1, PLAZA.Z))
	end)

	it("a loose beast faces where it runs", function()
		local id = dropped(PLAZA, true)
		ServerHarness.run(h, Config.LooseRiseSeconds + 1)
		local model = assert(h.root:FindFirstChild(id, true), "expected the model") :: Model
		local ran = (positionOf(id) - Vector3.new(PLAZA.X, 1, PLAZA.Z)).Unit
		expect(model:GetPivot().LookVector:Dot(ran) > 0.999).toBe(true)
	end)

	it("a loose beast blocks nobody", function()
		local id = dropped(PLAZA, true)
		local model = assert(h.root:FindFirstChild(id, true), "expected the model") :: Model
		local body = assert(model.PrimaryPart, "expected the body")
		expect({ body.CanCollide, body.CanQuery }).toEqual({ false, true })
	end)

	it("a loose beast is gone at its 10 s even between two checks", function()
		local id = dropped(PLAZA, false)
		ServerHarness.step(h, 9.95)
		ServerHarness.step(h, 0.1)
		expect(stateOf(id)).toBe("Gone")
	end)

	it("a frame after a capture at the instant of expiry leaves the beast carried", function()
		local id = dropped(PLAZA, false)
		local _, b = ServerHarness.enter(h, B, PLAZA - Vector3.new(5, 0, 0))
		expect(start(b, id).ok).toBe(true)
		h.clock:advance(Config.LooseSeconds)
		local finished = ServerHarness.act(h, b, "CaptureFinish", { beastId = id })
		ServerHarness.step(h, 1 / 60)

		expect({ finished.ok, stateOf(id) }).toEqual({ true, "Carried" })
	end)

	it("keeps a loose beast Persistent for every client", function()
		local id = dropped(PLAZA, false)
		local model = assert(h.root:FindFirstChild(id, true), "expected the model")
		expect((model :: Model).ModelStreamingMode).toBe(Enum.ModelStreamingMode.Persistent)
	end)
end)

describe("Beasts notice who sprints", function()
	it(
		"a sprinting player within 12 studs cannot capture that beast for 10 s, and others can",
		function()
			local id = h.ctx.Beasts.spawn(SPECIES, PLAZA)
			local playerA, a = ServerHarness.enter(h, A, PLAZA + Vector3.new(11, 0, 0))
			local _, b = ServerHarness.enter(h, B, PLAZA - Vector3.new(5, 0, 0))
			h.ctx.Movement.setSprint(a, true)
			ServerHarness.step(h, CYCLE_SECONDS)
			h.ctx.Movement.setSprint(a, false)
			ServerHarness.moveTo(h, playerA, PLAZA + Vector3.new(5, 0, 0))
			expect({ start(a, id), start(b, id) }).toEqual({
				{ ok = false, code = "noticed" },
				{ ok = true, value = true },
			})
			ServerHarness.step(h, 9.9)
			expect(start(a, id)).toEqual({ ok = false, code = "noticed" })
			ServerHarness.step(h, 0.2)
			expect(start(a, id).ok).toBe(true)
		end
	)

	it("a sprinting player at 13 studs is not noticed", function()
		local id = h.ctx.Beasts.spawn(SPECIES, PLAZA)
		local _, a = ServerHarness.enter(h, A, PLAZA + Vector3.new(13, 0, 0))
		h.ctx.Movement.setSprint(a, true)
		ServerHarness.step(h, CYCLE_SECONDS)

		expect(h.ctx.Movement.isSprinting(a)).toBe(true)
		expect(h.ctx.Beasts.noticedUntil(id, A)).toBeNil()
	end)

	it("a walking player within 12 studs is not noticed", function()
		local id = h.ctx.Beasts.spawn(SPECIES, PLAZA)
		local _, a = ServerHarness.enter(h, A, PLAZA + Vector3.new(11, 0, 0))
		ServerHarness.step(h, CYCLE_SECONDS)
		expect(h.ctx.Beasts.noticedUntil(id, A)).toBeNil()
		expect(h.ctx.Movement.isSprinting(a)).toBe(false)
	end)
end)

describe("Beasts say who they heard", function()
	it("once, until they forget", function()
		h.ctx.Beasts.spawn(SPECIES, PLAZA)
		h.ctx.Beasts.spawn(SPECIES, PLAZA + Vector3.new(2, 0, 0))
		local _, a = ServerHarness.enter(h, A, PLAZA + Vector3.new(5, 0, 0))
		ServerHarness.enter(h, B, PLAZA - Vector3.new(5, 0, 0))
		local heard = {}
		h.ctx.Beasts.Heard:Connect(function(session: Session)
			table.insert(heard, session.userId)
		end)
		h.ctx.Movement.setSprint(a, true)
		ServerHarness.run(h, 2)
		h.ctx.Movement.setSprint(a, false)
		expect(heard).toEqual({ A })
		ServerHarness.run(h, Config.NoticeSeconds + 1)
		h.ctx.Movement.setSprint(a, true)
		ServerHarness.step(h, CYCLE_SECONDS)
		expect(heard).toEqual({ A, A })
	end)
end)

describe("Beasts notice who sprints past", function()
	-- Outside the reach of a beast on the PLAZA, a stud off the line through it, on each side.
	local BEFORE, AFTER = PLAZA + Vector3.new(-13, 0, 1), PLAZA + Vector3.new(13, 0, 1)

	it("notices a sprinter who crosses between two checks", function()
		local id = h.ctx.Beasts.spawn(SPECIES, PLAZA)
		local player, a = ServerHarness.enter(h, A, BEFORE)
		h.ctx.Movement.setSprint(a, true)
		ServerHarness.step(h, CYCLE_SECONDS)
		expect(h.ctx.Beasts.noticedUntil(id, A)).toBeNil()

		ServerHarness.moveTo(h, player, AFTER)
		ServerHarness.step(h, CYCLE_SECONDS)

		expect(h.ctx.Beasts.noticedUntil(id, A)).toBe(h.clock:now() + Config.NoticeSeconds)
	end)

	it("does not notice who starts to sprint once past it", function()
		local id = h.ctx.Beasts.spawn(SPECIES, PLAZA)
		local player, a = ServerHarness.enter(h, A, BEFORE)
		ServerHarness.step(h, CYCLE_SECONDS)

		ServerHarness.moveTo(h, player, AFTER)
		h.ctx.Movement.setSprint(a, true)
		ServerHarness.step(h, CYCLE_SECONDS)

		expect(h.ctx.Beasts.noticedUntil(id, A)).toBeNil()
	end)

	it("takes no teleport and no new character for a way run", function()
		local id = h.ctx.Beasts.spawn(SPECIES, PLAZA)
		local player, a = ServerHarness.enter(h, A, BEFORE)
		h.ctx.Movement.setSprint(a, true)
		ServerHarness.step(h, CYCLE_SECONDS)

		h.ctx.Movement.teleport(a, CFrame.new(AFTER))
		ServerHarness.step(h, CYCLE_SECONDS)
		h.players:spawn(player, BEFORE)
		ServerHarness.step(h, CYCLE_SECONDS)

		expect(h.ctx.Beasts.noticedUntil(id, A)).toBeNil()
	end)
end)
