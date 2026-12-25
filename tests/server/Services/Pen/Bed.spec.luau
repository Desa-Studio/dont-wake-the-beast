--!strict
-- Tests for the Dream Bed (spec 010, P): a beast of the pen sleeps in it and wakes up one size bigger, also
-- while its player is away, and nothing on the way loses it, copies it or wakes it up early.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local A = 8000000001
local COMMON, RARE, LEGENDARY = "meadow_common", "meadow_rare", "meadow_legendary"
local MINUTE, HOUR = 60, 3600

type Session = Context.Session

local h: ServerHarness.Harness
local Pen: Context.PenService

local function boot()
	h = ServerHarness.boot()
	Pen = h.ctx.Pen
end

-- The player leaves, and comes back to another server `seconds` later.
local function comeBack(seconds: number): (Player, Session)
	local player = assert(h.ctx.PlayerSession.all()[1], "expected a session").player
	h.players:leave(player)
	local saved = PenSteps.saved(h, A)
	local at = h.wallNow() + seconds
	ServerHarness.destroy(h)
	jest.resetModules()
	boot()
	h.clock:advance(at - h.wallNow())
	h.store:seed(PenSteps.keyOf(A), saved)
	local again, session = ServerHarness.enter(h, A, Vector3.new(0, 3, -200))
	PenSteps.flush(h)
	return again, session
end

local function bed(session: Session, index: number, on: boolean): Context.ActionResult
	local entry = Pen.entriesOf(session)[index]
	local args = {
		index = index,
		species = entry.species,
		mutation = entry.mutation,
		size = entry.size,
		on = on,
	}
	return ServerHarness.act(h, session, "DreamBed", args)
end

-- A player with `beasts` whose first `done` dreams are over, and the one at `index` in the bed.
local function asleep(beasts: { PenSteps.Saved }, index: number, done: number?): (Player, Session)
	local player, session = PenSteps.seeded(h, A, { beasts = beasts, dreamsDone = done or 0 })
	expect(bed(session, index, true).ok).toBe(true)
	return player, session
end

local function sizes(session: Session): { string }
	local found = {}
	for _, entry in Pen.entriesOf(session) do
		table.insert(found, entry.size or "Normal")
	end
	return found
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("The Dream Bed", function()
	it(
		"wakes a beast up one size bigger after 10 minutes the first time, and the pen makes more",
		function()
			local player, session = asleep(PenSteps.beasts(2, COMMON), 2)
			local before = Pen.rateOf(session)
			ServerHarness.step(h, 10 * MINUTE - 2)
			expect(sizes(session)).toEqual({ "Normal", "Normal" })
			-- It makes its coins meanwhile.
			expect(Pen.rateOf(session)).toBe(before)

			ServerHarness.step(h, 3)

			expect(sizes(session)).toEqual({ "Normal", "Large" })
			expect(Pen.rateOf(session)).toBe(before * 1.25)
			expect(Pen.bedOf(session)).toBeNil()
			expect(ServerHarness.lastState(h, player, "woke")).toEqual({
				species = COMMON,
				size = "Large",
				number = 1,
			})
		end
	)

	it("takes one hour the second time and eight from the third on", function()
		local _, session = asleep(PenSteps.beasts(1, COMMON), 1, 1)
		expect(assert(Pen.bedOf(session), "expected a sleeper").seconds).toBe(HOUR)
		expect(bed(session, 1, false).ok).toBe(true)
		local profile = assert(session.profile, "expected the profile")
		profile.dreamsDone = 2
		expect(bed(session, 1, true).ok).toBe(true)
		expect(assert(Pen.bedOf(session), "expected a sleeper").seconds).toBe(8 * HOUR)
	end)
end)

describe("The Dream Bed, told to the others", function()
	it("tells who sleeps and until when, on the clock of the clients", function()
		local player, session = asleep({ { species = COMMON }, { species = RARE } }, 2)
		-- The messages to a client keep some distance.
		ServerHarness.run(h, 0.5)
		local shown = assert(Pen.bedOf(session), "expected a sleeper")
		expect(shown.index).toBe(2)
		expect(shown.entry.species).toBe(RARE)
		expect(math.abs(shown.wakesAt - h.clock:now() - 10 * MINUTE) < 1).toBe(true)
		local pen = ServerHarness.lastState(h, player, "pen") :: any
		expect(pen[1].wakesAt).toBeNil()
		expect(pen[2].wakesAt).toBeCloseTo(shown.wakesAt)
	end)

	it("says each change of the bed", function()
		local changes = 0
		Pen.BedChanged:Connect(function()
			changes += 1
		end)
		local _, session = asleep(PenSteps.beasts(1, COMMON), 1)
		ServerHarness.step(h, 0)
		expect(changes).toBe(1)
		bed(session, 1, false)
		ServerHarness.step(h, 0)
		expect(changes).toBe(2)
	end)
end)

describe("The Dream Bed, with its player away", function()
	it("goes on: an hour is left after seven, and the beast is big after eight", function()
		asleep(PenSteps.beasts(1, COMMON), 1, 2)

		local _, session = comeBack(7 * HOUR)
		expect(sizes(session)).toEqual({ "Normal" })
		local shown = assert(Pen.bedOf(session), "expected a sleeper")
		expect(math.abs(shown.wakesAt - h.clock:now() - HOUR) < 5).toBe(true)

		local player, later = comeBack(HOUR + 5)
		expect(sizes(later)).toEqual({ "Large" })
		expect(ServerHarness.stateCount(h, player, "woke")).toBe(1)
	end)

	it("wakes it up once: coming back again neither tells it nor grows it more", function()
		asleep(PenSteps.beasts(1, COMMON, nil), 1)
		comeBack(HOUR)
		local player, session = comeBack(24 * HOUR)
		expect(sizes(session)).toEqual({ "Large" })
		expect(ServerHarness.stateCount(h, player, "woke")).toBe(0)
		expect(assert(session.profile, "expected the profile").dreamsDone).toBe(1)
	end)

	it("pays the absence at what the pen made while it slept", function()
		asleep(PenSteps.beasts(1, COMMON), 1)
		local player = comeBack(HOUR)
		local absence = ServerHarness.lastState(h, player, "absence") :: any
		expect(math.abs(absence.coins - HOUR) < 5).toBe(true)
	end)

	it("never waits longer than a dream lasts, whatever hour was saved", function()
		local far = h.wallNow() + 1000 * HOUR
		local beasts = { { species = COMMON, wakesAt = far } }
		local _, session = PenSteps.seeded(h, A, { beasts = beasts, dreamsDone = 5 })
		local shown = assert(Pen.bedOf(session), "expected a sleeper")
		expect(shown.wakesAt <= h.clock:now() + 8 * HOUR + 1).toBe(true)
	end)
end)

describe("The Dream Bed keeps its beast", function()
	it("does not sell it, and selling another one leaves it asleep in its new place", function()
		local _, session = asleep(PenSteps.beasts(3, COMMON), 3)
		local sale = { index = 3, species = COMMON }
		expect(ServerHarness.act(h, session, "SellBeast", sale)).toEqual({
			ok = false,
			code = "asleep",
		})
		expect(ServerHarness.act(h, session, "SellBeast", { index = 1, species = COMMON }).ok).toBe(
			true
		)
		expect(assert(Pen.bedOf(session), "expected a sleeper").index).toBe(2)
	end)

	it("lets it out before its time as it was, and the dream does not count", function()
		local _, session = asleep(PenSteps.beasts(1, COMMON), 1)
		ServerHarness.step(h, 9 * MINUTE)
		expect(bed(session, 1, false).ok).toBe(true)
		ServerHarness.step(h, 2 * MINUTE)
		expect(sizes(session)).toEqual({ "Normal" })
		expect(assert(session.profile, "expected the profile").dreamsDone).toBe(0)
	end)
end)

describe("The Dream Bed and who gets in", function()
	it("takes one beast at a time, and none that cannot grow", function()
		local beasts = {
			{ species = COMMON },
			{ species = COMMON, size = "Large" },
			{ species = LEGENDARY },
			{ species = RARE },
		}
		local _, session = asleep(beasts, 1)
		expect(bed(session, 4, true)).toEqual({ ok = false, code = "bed_taken" })
		expect(bed(session, 1, true)).toEqual({ ok = false, code = "bed_taken" })
		expect(bed(session, 4, false)).toEqual({ ok = false, code = "not_asleep" })
		-- A client asks four times in two seconds at most.
		ServerHarness.step(h, 2)
		expect(bed(session, 1, false).ok).toBe(true)
		expect(bed(session, 2, true)).toEqual({ ok = false, code = "no_growth" })
		expect(bed(session, 3, true)).toEqual({ ok = false, code = "no_growth" })
	end)

	it(
		"has another one follow the player meanwhile, and the chosen one again afterwards",
		function()
			local names = require(ReplicatedStorage.Shared.Config.Companions).Attributes
			local key = names.Key
			local beasts = { { species = COMMON }, { species = RARE } }
			local player, session = PenSteps.seeded(h, A, { beasts = beasts, companion = COMMON })
			expect(player:GetAttribute(key)).toBe(COMMON)
			bed(session, 1, true)
			ServerHarness.step(h, 0)
			expect(player:GetAttribute(key)).toBe(RARE)
			ServerHarness.step(h, 10 * MINUTE + 1)
			expect(player:GetAttribute(key)).toBe(COMMON)
		end
	)
end)
