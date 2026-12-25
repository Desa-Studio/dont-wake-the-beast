--!strict
-- Tests for Pen, coins: what a pen makes while the player is away and online, and the plate that
-- moves the whole coins to the balance (decisions D62, D63).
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

local A, B = 8000000001, 8000000002
local COMMON = "meadow_common"
local HOUR = 3600

local h: ServerHarness.Harness
local Wallet: Context.WalletService
-- How many times CoinsChanged and Collected fired.
local coinChanges: number
local collects: number

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	h = ServerHarness.boot()
	Wallet = h.ctx.Wallet
	coinChanges, collects = 0, 0
	Wallet.CoinsChanged:Connect(function()
		coinChanges += 1
	end)
	h.ctx.Pen.Collected:Connect(function()
		collects += 1
	end)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Pen on load", function()
	it("a new player has coins 0, an empty pen of 10 and nothing uncollected", function()
		local player = ServerHarness.enter(h, A, Vector3.new(0, 3, -200))
		PenSteps.flush(h)

		expect(ServerHarness.lastState(h, player, "coins")).toBe(0)
		expect(ServerHarness.lastState(h, player, "pen")).toEqual({})
		expect(ServerHarness.lastState(h, player, "penCapacity")).toBe(10)
		expect(PenSteps.uncollected(h, player).value < 1).toBe(true)
	end)

	it(
		"finds the coins of 10 minutes away with 3 Commons and collects them on the plate (E08)",
		function()
			local beasts = PenSteps.beasts(3, COMMON)
			local player, session =
				PenSteps.seeded(h, A, { beasts = beasts, settledAt = h.wallNow() - 600 })
			expect(PenSteps.uncollected(h, player).value).toBe(1800)
			expect(ServerHarness.lastState(h, player, "absence")).toEqual({
				coins = 1800,
				seconds = 600,
				isMost = false,
			})

			PenSteps.onPlate(h, player)

			expect(Wallet.balanceOf(session) >= 1800).toBe(true)
			expect(PenSteps.uncollected(h, player).value < 1).toBe(true)
		end
	)
end)

describe("Pen on load after long", function()
	it("counts at most 2 hours away", function()
		local beasts = PenSteps.beasts(1, COMMON)
		local player =
			PenSteps.seeded(h, A, { beasts = beasts, settledAt = h.wallNow() - 3 * HOUR })

		expect(PenSteps.uncollected(h, player).value).toBe(7200)
		expect(ServerHarness.lastState(h, player, "absence")).toEqual({
			coins = 7200,
			seconds = 3 * HOUR,
			isMost = true,
		})
	end)

	it("counts at most half of the next rebirth, on top of what was left on the pen", function()
		local player = PenSteps.seeded(h, A, {
			beasts = PenSteps.beasts(5, "meadow_epic"),
			rebirths = 1,
			uncollected = 900000,
			settledAt = h.wallNow() - 3 * HOUR,
		})

		expect(PenSteps.uncollected(h, player).value).toBe(900000 + 75000)
		expect(ServerHarness.lastState(h, player, "absence")).toEqual({
			coins = 75000,
			seconds = 3 * HOUR,
			isMost = true,
		})
	end)

	it("counts nothing for a settledAt in the future", function()
		local beasts = PenSteps.beasts(3, COMMON)
		local fields = { beasts = beasts, uncollected = 50, settledAt = h.wallNow() + HOUR }
		local player, session = PenSteps.seeded(h, A, fields)

		expect(PenSteps.uncollected(h, player).value).toBe(50)
		expect(ServerHarness.lastState(h, player, "absence")).toEqual({
			coins = 0,
			seconds = 0,
			isMost = false,
		})
		local profile = assert(session.profile, "expected the profile")
		expect(profile.settledAt).toBe(h.wallNow())
	end)
end)

describe("Pen collect plate", function()
	it("collects exactly 10,000 on the plate (E16)", function()
		local player, session =
			PenSteps.seeded(h, A, { uncollected = 10000, settledAt = h.wallNow() })

		PenSteps.onPlate(h, player)

		expect(Wallet.balanceOf(session)).toBe(10000)
		expect(PenSteps.uncollected(h, player).value).toBe(0)
	end)

	it("collects nothing on another player's plate", function()
		local player, session =
			PenSteps.seeded(h, A, { uncollected = 100, settledAt = h.wallNow() })
		PenSteps.seeded(h, B, {})

		PenSteps.onPlateOf(h, player, 2)

		expect(Wallet.balanceOf(session)).toBe(0)
		expect(PenSteps.uncollected(h, player).value).toBe(100)
		expect(collects).toBe(0)
	end)

	it("collects when stepping on the plate and then at most every 0.5 s", function()
		-- An Epic makes 20 coins a second: every check has whole coins to collect.
		local beasts = PenSteps.beasts(1, "meadow_epic")
		local player = PenSteps.seeded(h, A, { beasts = beasts, settledAt = h.wallNow() })
		ServerHarness.run(h, 1)

		PenSteps.onPlate(h, player)
		expect(collects).toBe(1)
		ServerHarness.run(h, 0.2)
		expect(collects).toBe(1)
		ServerHarness.run(h, 0.4)
		expect(collects).toBe(2)
	end)

	it("does nothing on the plate while there is less than one whole coin", function()
		local player = PenSteps.seeded(h, A, { uncollected = 0.5, settledAt = h.wallNow() })
		local published = ServerHarness.stateCount(h, player, "uncollected")

		PenSteps.onPlate(h, player)
		ServerHarness.run(h, 1)

		expect({ coinChanges, collects }).toEqual({ 0, 0 })
		expect(ServerHarness.stateCount(h, player, "uncollected")).toBe(published)
	end)
end)
