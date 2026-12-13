--!strict
-- Tests for the Energy Drink of Treadmill (decision D72): bought through Wallet at the price of the
-- treadmill level, it doubles the gain for 300 s, another one adds 300 s to the one running, and it
-- keeps running while the player is away. A drink end or Speed that is not a finite number
-- inflates nothing.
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

type Session = Context.Session

local A = 8000000001
-- On the own treadmill of plot 1, the plot of the first player to enter.
local ON_TREADMILL = Vector3.new(-161, 3, 12)
-- Long enough for PlayerStateSync to send again to the same player.
local SEND_SECONDS = 0.1

local h: ServerHarness.Harness
local Log: typeof(require(ReplicatedStorage.Shared.Infra.Log))
-- The reason of every coin change, in order.
local reasons: { string }

-- A player with `fields` saved over the template, standing on their own treadmill.
local function enter(fields: PenSteps.Saved): (Player, Session)
	h.store:seed(PenSteps.keyOf(A), PenSteps.profile(fields))
	local player, session = ServerHarness.enter(h, A, ON_TREADMILL)
	ServerHarness.step(h, SEND_SECONDS)
	return player, session
end

local function act(session: Session, name: string): Context.ActionResult
	local result = ServerHarness.act(h, session, name, {})
	ServerHarness.step(h, SEND_SECONDS)
	return result
end

-- Trains for `seconds` and gets off.
local function train(session: Session, seconds: number)
	ServerHarness.act(h, session, "TreadmillMount", {})
	ServerHarness.run(h, seconds)
	ServerHarness.act(h, session, "TreadmillDismount", {})
end

local function profileOf(session: Session)
	return assert(session.profile, "expected a loaded profile")
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	Log = require(ReplicatedStorage.Shared.Infra.Log)
	h = ServerHarness.boot()
	reasons = {}
	h.ctx.Wallet.CoinsChanged:Connect(function(_session: Session, _delta: number, reason: string)
		table.insert(reasons, reason)
	end)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("BuyEnergyDrink", function()
	it("charges 2,000 coins for a drink through Wallet and doubles the gain", function()
		local player, session = enter({ coins = 2500 })
		local boughtAt, boughtWall = h.clock:now(), h.wallNow()

		expect(act(session, "BuyEnergyDrink").ok).toBe(true)

		expect(h.ctx.Wallet.balanceOf(session)).toBe(500)
		expect(reasons).toEqual({ "drink" })
		expect(ServerHarness.lastState(h, player, "drinkUntil")).toBeCloseTo(boughtAt + 300)
		expect(profileOf(session).drinkUntil).toBeCloseTo(boughtWall + 300)
		train(session, 10)
		expect(h.ctx.Treadmill.speedOf(session)).toBeCloseTo(100)
	end)

	it("adds 300 s to the end of a drink that runs", function()
		local player, session = enter({ coins = 4500 })
		local boughtAt = h.clock:now()

		act(session, "BuyEnergyDrink")
		ServerHarness.run(h, 100)
		act(session, "BuyEnergyDrink")

		expect(h.ctx.Wallet.balanceOf(session)).toBe(500)
		expect(ServerHarness.lastState(h, player, "drinkUntil")).toBeCloseTo(boughtAt + 600)
	end)

	it("refuses a drink without the coins and changes nothing", function()
		local player, session = enter({ coins = 1999 })

		expect(act(session, "BuyEnergyDrink")).toEqual({ ok = false, code = "no_coins" })

		expect(h.ctx.Wallet.balanceOf(session)).toBe(1999)
		expect(reasons).toEqual({})
		expect(profileOf(session).drinkUntil).toBe(0)
		expect(ServerHarness.lastState(h, player, "drinkUntil")).toBeNil()
	end)
end)

describe("BuyEnergyDrink again and while training", function()
	it("buys once for a repeated opId", function()
		local _, session = enter({ coins = 2500 })

		local first, second = PenSteps.dispatchTwice(h, session, "BuyEnergyDrink", {})

		expect(first.ok).toBe(true)
		expect(second).toEqual(first)
		expect(h.ctx.Wallet.balanceOf(session)).toBe(500)
	end)

	it("boosts a player who is already training from the moment of the purchase", function()
		local _, session = enter({ coins = 2500 })

		ServerHarness.act(h, session, "TreadmillMount", {})
		ServerHarness.run(h, 10)
		ServerHarness.act(h, session, "BuyEnergyDrink", {})
		ServerHarness.run(h, 10)
		ServerHarness.act(h, session, "TreadmillDismount", {})

		expect(h.ctx.Treadmill.speedOf(session)).toBeCloseTo(150)
	end)
end)

describe("Energy Drink in time", function()
	it("splits the gain where the drink runs out", function()
		local _, session = enter({ coins = 2500 })

		ServerHarness.act(h, session, "BuyEnergyDrink", {})
		ServerHarness.run(h, 290)
		train(session, 20)

		expect(h.ctx.Treadmill.speedOf(session)).toBeCloseTo(150)
	end)

	it("keeps running while away (D72)", function()
		local player, session = enter({ coins = 2500 })
		local endsAt = h.wallNow() + 300
		act(session, "BuyEnergyDrink")

		h.players:leave(player)
		ServerHarness.run(h, 400)
		local back, again = ServerHarness.enter(h, A, ON_TREADMILL)
		ServerHarness.step(h, SEND_SECONDS)

		expect(ServerHarness.lastState(h, back, "drinkUntil")).toBeNil()
		expect(profileOf(again).drinkUntil).toBeCloseTo(endsAt)
		expect(PenSteps.saved(h, A).drinkUntil).toBeCloseTo(endsAt)
	end)

	it("tells a returning player when the drink still running ends", function()
		local player, session = enter({ coins = 2500 })
		local boughtAt = h.clock:now()
		act(session, "BuyEnergyDrink")

		h.players:leave(player)
		ServerHarness.run(h, 100)
		local back, again = ServerHarness.enter(h, A, ON_TREADMILL)
		ServerHarness.step(h, SEND_SECONDS)

		-- The wall clock and the shared one move together: the end is the same moment.
		expect(ServerHarness.lastState(h, back, "drinkUntil")).toBeCloseTo(boughtAt + 300)
		train(again, 10)
		expect(h.ctx.Treadmill.speedOf(again)).toBeCloseTo(100)
	end)
end)

describe("Energy Drink running out", function()
	it("clears the drink for the client once it ran out", function()
		local player, session = enter({ coins = 2500 })

		act(session, "BuyEnergyDrink")
		ServerHarness.run(h, 299)
		expect(ServerHarness.lastState(h, player, "drinkUntil")).never.toBeNil()
		ServerHarness.run(h, 2)

		expect(ServerHarness.lastState(h, player, "drinkUntil")).toBeNil()
	end)
end)

describe("Treadmill against numbers that are not finite", function()
	-- Since R001-T053 ProfileRules.validate refuses such a profile on load (decision D74), so the
	-- guard of Treadmill never gets one from the store: the player is kicked, nothing is sent and
	-- the saved end stays as it was.
	it("never gets a saved drink end that is not a finite number", function()
		for _, drinkUntil in { 0 / 0, math.huge } do
			jest.resetModules()
			ServerHarness.destroy(h)
			h = ServerHarness.boot()
			h.store:seed(PenSteps.keyOf(A), PenSteps.profile({ drinkUntil = drinkUntil }))

			local player = h.players:join(A)
			h.store:answer()
			ServerHarness.step(h, SEND_SECONDS)

			expect(h.players:kickMessage(player)).never.toBeNil()
			expect(ServerHarness.lastState(h, player, "drinkUntil")).toBeNil()
			local saved = PenSteps.saved(h, A).drinkUntil
			expect(saved ~= saved or saved == math.huge).toBe(true)
		end
	end)

	it("refuses to write a Speed that is not a finite number and counts it", function()
		-- Written after the load: ProfileRules.validate refuses it in a saved profile (D74).
		local _, session = enter({})
		profileOf(session).speed = math.huge
		local before = Log.counter("Treadmill", "bad_speed")

		act(session, "TreadmillMount")
		ServerHarness.step(h, 1)

		expect(Log.counter("Treadmill", "bad_speed")).toBe(before + 1)
		expect(h.ctx.Treadmill.isTraining(session)).toBe(false)
	end)
end)
