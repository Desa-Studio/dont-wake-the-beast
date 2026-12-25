--!strict
-- Tests for Codes (spec 007, I1-T2): a gift code gives once what the live config says, and nothing that
-- is typed, nor anything written wrong there, breaks the server. The codes here are made up.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Codes)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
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

local A = 8000000001
local HOUR = 3600
local SHARE = 0.01

local h: ServerHarness.Harness
local Log: typeof(require(ReplicatedStorage.Shared.Infra.Log))

-- Publishes FAKEONE, which gives 1 hundredth and a Second Chance for an hour, and lets it arrive.
local function publishOne()
	h.giftCodes:publish({ FAKEONE = { share = 1, chances = 1, endsAt = h.wallNow() + HOUR } })
	ServerHarness.step(h, 0)
end

local function redeem(session: Session, code: string): Context.ActionResult
	return ServerHarness.act(h, session, "RedeemCode", { code = code })
end

-- The code of the refusal of `result`, or "ok".
local function outcome(result: Context.ActionResult): string
	return if result.ok then "ok" else result.code
end

local function has(session: Session): { coins: number, chances: number, codes: { string } }
	local profile = assert(session.profile, "expected a profile")
	return { coins = profile.coins, chances = profile.secondChances, codes = profile.codes }
end

beforeEach(function()
	jest.resetModules()
	Log = require(ReplicatedStorage.Shared.Infra.Log)
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Codes", function()
	it("gives what a code gives, saves it and tells the client", function()
		publishOne()
		local player, session = PenSteps.seeded(h, A, { coins = 5 })
		local coins = Rebirth.Steps[1].Coins * SHARE

		local result = redeem(session, "fake-one")
		ServerHarness.step(h, 0.1)

		expect(result).toEqual({ ok = true, value = { coins = coins, chances = 1 } })
		expect(has(session)).toEqual({ coins = 5 + coins, chances = 1, codes = { "FAKEONE" } })
		expect(PenSteps.saved(h, A).codes).toEqual({ "FAKEONE" })
		expect(ServerHarness.lastState(h, player, "coins")).toBe(5 + coins)
		expect((ServerHarness.lastState(h, player, "shop") :: any).secondChances).toBe(1)
	end)

	it("pays more to who is further on, always the same for the same rebirths", function()
		publishOne()
		local _, session = PenSteps.seeded(h, A, { rebirths = 4 })
		assert(redeem(session, "FAKEONE").ok, "expected a gift")
		expect(has(session).coins).toBe(Rebirth.Steps[5].Coins * SHARE)
	end)

	it("follows what is published while the server runs", function()
		local _, session = PenSteps.seeded(h, A, {})
		expect(outcome(redeem(session, "FAKEONE"))).toBe("unknown_code")
		publishOne()
		expect(outcome(redeem(session, "FAKEONE"))).toBe("ok")
		h.giftCodes:publish({ FAKETWO = { chances = 1, endsAt = h.wallNow() + HOUR } })
		ServerHarness.step(h, 0)
		expect(outcome(redeem(session, "FAKETWO"))).toBe("ok")
	end)

	it("ends when it says, and answers the same for one to come and for none", function()
		local now = h.wallNow()
		h.giftCodes:publish({
			FAKEONE = { chances = 1, endsAt = now + HOUR },
			FAKESOON = { chances = 1, startsAt = now + HOUR, endsAt = now + 2 * HOUR },
		})
		local _, session = PenSteps.seeded(h, A, {})
		expect(outcome(redeem(session, "FAKESOON"))).toBe("unknown_code")
		ServerHarness.step(h, HOUR)
		expect(outcome(redeem(session, "FAKEONE"))).toBe("expired")
		expect(outcome(redeem(session, "FAKESOON"))).toBe("ok")
	end)
end)

describe("Codes when the live config fails", function()
	it("reads it again after RetrySeconds", function()
		h.giftCodes.mode = "throws"
		publishOne()
		local _, session = PenSteps.seeded(h, A, {})
		expect(outcome(redeem(session, "FAKEONE"))).toBe("unknown_code")
		h.giftCodes.mode = "works"
		ServerHarness.run(h, Config.RetrySeconds)
		expect(outcome(redeem(session, "FAKEONE"))).toBe("ok")
	end)

	it("keeps the codes it had", function()
		publishOne()
		h.giftCodes.mode = "throws"
		h.giftCodes.Changed:Fire()
		ServerHarness.step(h, 0)
		local _, session = PenSteps.seeded(h, A, {})
		expect(outcome(redeem(session, "FAKEONE"))).toBe("ok")
	end)

	it("leaves out what is written wrong, without a word of the code in the log", function()
		local said: { string } = {}
		jest.spyOn(Log, "warn").mockImplementation(function(scope: string, text: string)
			table.insert(said, `{scope} {text}`)
		end)
		h.giftCodes:publish({
			FAKEBAD = { share = 99, endsAt = h.wallNow() + HOUR },
			FAKEONE = { chances = 1, endsAt = h.wallNow() + HOUR },
		})
		ServerHarness.step(h, 0)
		local _, session = PenSteps.seeded(h, A, {})
		expect(outcome(redeem(session, "FAKEBAD"))).toBe("unknown_code")
		expect(outcome(redeem(session, "FAKEONE"))).toBe("ok")
		expect(#said).toBe(1)
		expect(string.find(said[1], "FAKE")).toBeNil()
		jest.restoreAllMocks()
	end)
end)
