--!strict
-- Tests for Switches: what the team turns off with the game running stops for everybody, nobody loses anything,
-- and a live config that fails changes nothing (spec 011, AD).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local GuardsConfig = require(ReplicatedStorage.Shared.Config.Guards)
local Config = require(ReplicatedStorage.Shared.Config.Switches)
local PeddlerRules = require(ReplicatedStorage.Shared.Rules.PeddlerRules)
local SwitchRules = require(ReplicatedStorage.Shared.Rules.SwitchRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local GuardSteps = require(ReplicatedStorage.Tests.server.Services.GuardSteps)
local PeddlerSteps = require(ReplicatedStorage.Tests.server.Services.PeddlerSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local A = 8000000001
local KEYS = Config.Keys
local RARE, COMMON = "meadow_rare", "meadow_common"
-- Long enough for PlayerStateSync to send what changed.
local SEND_SECONDS = 0.2

local h: ServerHarness.Harness

-- Publishes `raw` in the live config and lets it arrive.
local function publish(raw: unknown)
	h.switches:publish(raw)
	ServerHarness.step(h, 0)
	ServerHarness.step(h, SEND_SECONDS)
end

local function told(player: Player): unknown
	return ServerHarness.lastState(h, player, "switchedOff")
end

local function bed(session: Session, on: boolean): Context.ActionResult
	local entry = h.ctx.Pen.entriesOf(session)[1]
	return ServerHarness.act(h, session, "DreamBed", {
		index = 1,
		species = entry.species,
		mutation = entry.mutation,
		size = entry.size,
		on = on,
	})
end

beforeEach(function()
	jest.resetModules()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Switches", function()
	it("tells each player only what is off, also who enters later", function()
		h = ServerHarness.boot()
		local player = PenSteps.seeded(h, A, {})
		ServerHarness.step(h, SEND_SECONDS)
		expect(told(player)).toBeNil()

		publish({ [KEYS.Sam] = false, [KEYS.Mother] = false, [KEYS.MotherPercent] = 5 })
		local later = PenSteps.seeded(h, A + 1, {})
		ServerHarness.step(h, SEND_SECONDS)

		-- Nothing of the mother: how often she comes is nobody's business.
		expect(told(player)).toEqual({ Sam = true })
		expect(told(later)).toEqual({ Sam = true })

		publish({})
		expect(told(player)).toBeNil()
	end)

	it("goes by what it comes with while the live config fails, and reads it again", function()
		h = ServerHarness.boot()
		h.switches.mode = "throws"
		publish({ [KEYS.Bed] = false })
		expect(h.ctx.Switches.values().bed).toBe(true)

		h.switches.mode = "works"
		ServerHarness.step(h, Config.RetrySeconds + 1)
		expect(h.ctx.Switches.values().bed).toBe(false)

		-- What it knew last stays when it fails later.
		h.switches.mode = "throws"
		publish({})
		expect(h.ctx.Switches.values().bed).toBe(false)
	end)

	it("goes on with what it knew while the live config does not answer", function()
		h = ServerHarness.boot()
		h.switches.mode = "hangs"
		publish({ [KEYS.Bed] = false })
		expect(h.ctx.Switches.values()).toEqual(SwitchRules.Factory)
	end)
end)

describe("The mother switched off", function()
	it("comes after nobody, not even for the first time", function()
		h = GuardSteps.boot()
		publish({ [KEYS.Mother] = false })
		local _, session = GuardSteps.take(h, A, RARE)
		h.ctx.Trip.cancel(session)
		assert(session.profile, "expected a profile").metMom = nil
		GuardSteps.capture(h, session, RARE)
		ServerHarness.run(h, 1)
		expect(#GuardSteps.guards(h)).toBe(0)
	end)

	it("goes back to sleep if she was running, without a bite or a coin", function()
		h = GuardSteps.boot()
		local player, session = GuardSteps.take(h, A, RARE)
		GuardSteps.runUntil(h, "Run", 5)
		local coins = h.ctx.Wallet.balanceOf(session)

		publish({ [KEYS.Mother] = false })
		ServerHarness.run(h, GuardsConfig.LeaveSeconds + 0.5)

		expect(#GuardSteps.guards(h)).toBe(0)
		expect(h.ctx.Trip.countOf(session)).toBe(1)
		expect(h.ctx.Wallet.balanceOf(session)).toBe(coins)
		expect(GuardSteps.told(h, player)).toEqual({ "woke" })
	end)
end)

describe("How often a mother comes", function()
	it("is what the switch says, and never with 0", function()
		h = GuardSteps.boot(1)
		for _, percent in { 0, 20 } do
			publish({ [KEYS.MotherPercent] = percent })
			local _, session = ServerHarness.enter(h, A + percent, GuardSteps.MEADOW)
			h.ctx.Treadmill.addSpeed(session, GuardSteps.TRAINED)
			assert(session.profile, "expected a profile").metMom = true
			local came = 0
			for _ = 1, 40 do
				GuardSteps.capture(h, session, RARE)
				came += #GuardSteps.guards(h)
				h.ctx.Trip.cancel(session)
				ServerHarness.run(h, GuardsConfig.LeaveSeconds + 0.4)
			end
			if percent == 0 then
				expect(came).toBe(0)
			else
				expect(came > 1 and came < 18).toBe(true)
			end
		end
	end)

	it("is still never where the game comes without her", function()
		h = GuardSteps.boot(0)
		publish({ [KEYS.Mother] = true, [KEYS.MotherPercent] = 50 })
		GuardSteps.take(h, A, RARE)
		ServerHarness.run(h, 1)
		expect(#GuardSteps.guards(h)).toBe(0)
	end)
end)

describe("Sam switched off", function()
	local RICH = { coins = 1e9, beasts = PenSteps.beasts(2, COMMON) }

	local function stockOf(player: Player): any
		return ServerHarness.lastState(h, player, "peddler")
	end

	it("sells nothing from then on and charges nothing", function()
		h = ServerHarness.boot()
		local player, session = PenSteps.seeded(h, A, RICH)
		PeddlerSteps.open(h)
		PeddlerSteps.toHim(h, session)
		expect(#stockOf(player).offers).toBe(3)

		publish({ [KEYS.Sam] = false })

		expect(stockOf(player)).toBeNil()
		local visit = PeddlerRules.at(h.ctx.Night.now()).visit
		local coins = h.ctx.Wallet.balanceOf(session)
		local answer = ServerHarness.act(h, session, "BuyFromPeddler", { visit = visit, shelf = 1 })
		expect(answer.ok == false and answer.code).toBe("peddler_gone")
		expect(h.ctx.Wallet.balanceOf(session)).toBe(coins)
		-- Nor the next nights, nor to who enters.
		PeddlerSteps.open(h)
		expect(stockOf(player)).toBeNil()
		expect(stockOf((PenSteps.seeded(h, A + 1, RICH)))).toBeNil()
	end)

	it("sells again once he is back on, and keeps his prices when another switch moves", function()
		h = ServerHarness.boot()
		publish({ [KEYS.Sam] = false })
		local player, session = PenSteps.seeded(h, A, RICH)
		PeddlerSteps.open(h)

		publish({})
		local before = stockOf(player)
		expect(#before.offers).toBe(3)

		h.ctx.Pen.admit(session, { species = "meadow_epic" })
		publish({ [KEYS.Bed] = false })
		expect(stockOf(player)).toEqual(before)
	end)
end)

describe("The Dream Bed switched off", function()
	it("takes no other beast, and says why", function()
		h = ServerHarness.boot()
		local _, session = PenSteps.seeded(h, A, { beasts = PenSteps.beasts(1, COMMON) })
		publish({ [KEYS.Bed] = false })

		local answer = bed(session, true)
		expect(answer.ok == false and answer.code).toBe("bed_closed")
		expect(h.ctx.Pen.entriesOf(session)).toEqual({ { species = COMMON } })

		publish({})
		expect(bed(session, true).ok).toBe(true)
	end)

	it("lets the one that sleeps in it finish its dream, and gives it back", function()
		h = ServerHarness.boot()
		local _, session = PenSteps.seeded(h, A, { beasts = PenSteps.beasts(1, COMMON) })
		expect(bed(session, true).ok).toBe(true)

		publish({ [KEYS.Bed] = false })
		expect(h.ctx.Pen.countOf(session)).toBe(1)
		expect(h.ctx.Pen.bedOf(session)).never.toBeNil()
		ServerHarness.step(h, 601)

		expect(h.ctx.Pen.bedOf(session)).toBeNil()
		expect(h.ctx.Pen.entriesOf(session)).toEqual({ { species = COMMON, size = "Large" } })
	end)

	it("lets the one that sleeps in it out before its time", function()
		h = ServerHarness.boot()
		local _, session = PenSteps.seeded(h, A, { beasts = PenSteps.beasts(1, COMMON) })
		bed(session, true)
		publish({ [KEYS.Bed] = false })
		expect(bed(session, false).ok).toBe(true)
		expect(h.ctx.Pen.entriesOf(session)).toEqual({ { species = COMMON } })
	end)
end)
