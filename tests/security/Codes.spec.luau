--!strict
-- Attacks on the gift codes (spec 007, I1-T2): by brute force, twice at once, with a code that is over
-- and from two servers. The codes here are made up.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Codes)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local ATTACKER = 8000000001
local OTHER = 8000000002
local HOUR = 3600
-- Long enough for the rate of the action to let one more through.
local PAUSE = 1

local h: ServerHarness.Harness

local function redeem(session: Session, code: string): string
	local result = ServerHarness.act(h, session, "RedeemCode", { code = code })
	return if result.ok then "ok" else result.code
end

-- The attacker types `count` wrong codes, as fast as the server takes them.
local function guess(session: Session, count: number)
	for index = 1, count do
		redeem(session, `FAKEGUESS{index}`)
		ServerHarness.step(h, PAUSE)
	end
end

beforeEach(function()
	-- As in Mayhem.spec: a long run without yielding is stopped.
	task.wait()
	jest.resetModules()
	h = ServerHarness.boot()
	h.giftCodes:publish({ FAKEONE = { chances = 1, endsAt = h.wallNow() + HOUR } })
	ServerHarness.step(h, 0)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Who tries codes until one works", function()
	it("has to wait after Guesses, even with the right one", function()
		local _, session = PenSteps.seeded(h, ATTACKER, {})
		guess(session, Config.Guesses)
		expect(redeem(session, "FAKEONE")).toBe("too_many")
		ServerHarness.step(h, Config.GuessSeconds)
		expect(redeem(session, "FAKEONE")).toBe("ok")
	end)

	it("does not get around it by leaving and coming back", function()
		local player, session = PenSteps.seeded(h, ATTACKER, {})
		guess(session, Config.Guesses)
		h.players:leave(player)
		local _, again = PenSteps.seeded(h, ATTACKER, {})
		expect(redeem(again, "FAKEONE")).toBe("too_many")
	end)

	it("does not make anybody else wait", function()
		local _, session = PenSteps.seeded(h, ATTACKER, {})
		local _, other = PenSteps.seeded(h, OTHER, {})
		guess(session, Config.Guesses)
		expect(redeem(other, "FAKEONE")).toBe("ok")
	end)

	it("tries less than ten codes a minute, however many it sends", function()
		local _, session = PenSteps.seeded(h, ATTACKER, {})
		local tried = 0
		for index = 1, 600 do
			if redeem(session, `FAKEGUESS{index}`) == "unknown_code" then
				tried += 1
			end
			ServerHarness.step(h, 0.5)
		end
		expect(tried).toBeLessThanOrEqual(Config.Guesses * 5)
	end)
end)

describe("Who asks for a code more than once", function()
	it("gets it once from many requests in the same frame", function()
		local _, session = PenSteps.seeded(h, ATTACKER, {})
		local answers = {}
		-- Each one on its own thread: if the answer ever waited halfway, the others would get in.
		for index = 1, 3 do
			task.spawn(function()
				answers[index] = redeem(session, "FAKEONE")
			end)
		end
		expect(answers).toEqual({ "ok", "already_redeemed", "already_redeemed" })
		expect(assert(session.profile).secondChances).toBe(1)
	end)

	it("gets it once however it is written", function()
		local _, session = PenSteps.seeded(h, ATTACKER, {})
		expect(redeem(session, "FAKEONE")).toBe("ok")
		expect(redeem(session, "f-a-k-e-o-n-e")).toBe("already_redeemed")
	end)

	it("gets nothing on another server that takes the profile", function()
		local player, session = PenSteps.seeded(h, ATTACKER, {})
		expect(redeem(session, "FAKEONE")).toBe("ok")
		-- The other server asks for the profile: this one saves it for the last time and lets go.
		h.store:stealSession(PenSteps.keyOf(ATTACKER))
		expect(redeem(session, "FAKEONE")).toBe("not_ready")
		h.players:leave(player)

		local saved = PenSteps.saved(h, ATTACKER)
		ServerHarness.destroy(h)
		jest.resetModules()
		h = ServerHarness.boot()
		h.giftCodes:publish({ FAKEONE = { chances = 1, endsAt = h.wallNow() + HOUR } })
		ServerHarness.step(h, 0)
		local _, there = PenSteps.seeded(h, ATTACKER, saved)
		expect(redeem(there, "FAKEONE")).toBe("already_redeemed")
		expect(assert(there.profile).secondChances).toBe(1)
	end)
end)

describe("Who types something else", function()
	it("gets nothing and breaks nothing", function()
		local _, session = PenSteps.seeded(h, ATTACKER, {})
		local typed: { any } = {
			"",
			string.rep("A", Config.MaxLength + 1),
			string.rep("A", 100000),
			"%a%a%a%a",
			"FAKEONE\0",
			"../../x",
			7,
			{ "FAKEONE" },
			true,
		}
		for index, code in typed do
			ServerHarness.step(h, PAUSE)
			expect({ index, redeem(session, code) }).toEqual({ index, "bad_request" })
		end
		for index, code in { "------", "a:b:c:d", "FAKEON", "__________" } do
			ServerHarness.step(h, PAUSE)
			expect({ index, redeem(session, code) }).toEqual({ index, "unknown_code" })
		end
		expect(assert(session.profile).codes).toEqual({})
	end)
end)
