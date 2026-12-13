--!strict
-- Tests for Wallet: the only module that changes a player's coins (guide, "Datos y compras", 5).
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

local USER_ID = 8000000001

local h: ServerHarness.Harness
local Wallet: Context.WalletService
-- Every CoinsChanged, as { delta, reason, balance }.
local changes: { { unknown } }

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	h = ServerHarness.boot()
	Wallet = h.ctx.Wallet
	changes = {}
	Wallet.CoinsChanged:Connect(function(_session: Session, delta: number, reason, balance: number)
		table.insert(changes, { delta, reason, balance })
	end)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Wallet.change", function()
	it(
		"changes the balance, publishes coins and fires CoinsChanged with delta, reason and balance",
		function()
			local player, session = PenSteps.seeded(h, USER_ID, { coins = 40 })

			local result = Wallet.change(session, 25, "dev")
			ServerHarness.run(h, 0.2)

			expect(result).toEqual({ ok = true, value = 65 })
			expect(Wallet.balanceOf(session)).toBe(65)
			expect(ServerHarness.lastState(h, player, "coins")).toBe(65)
			expect(changes).toEqual({ { 25, "dev", 65 } })
		end
	)

	it("refuses a change that would go below 0 and changes nothing", function()
		local player, session = PenSteps.seeded(h, USER_ID, { coins = 40 })

		local result = Wallet.change(session, -41, "upgrade")

		expect(result).toEqual({ ok = false, code = "insufficient" })
		expect(Wallet.balanceOf(session)).toBe(40)
		expect(ServerHarness.lastState(h, player, "coins")).toBe(40)
		expect(changes).toEqual({})
	end)

	it("throws on a delta that is not a whole number", function()
		local _, session = PenSteps.seeded(h, USER_ID, { coins = 40 })

		for _, delta in { 1.5, 0 / 0, math.huge } do
			expect(function()
				Wallet.change(session, delta, "dev")
			end).toThrow("whole number")
		end
		expect(Wallet.balanceOf(session)).toBe(40)
	end)

	it("refuses a session that is not ready with not_ready", function()
		local player = h.players:join(USER_ID)
		local session = assert(h.ctx.PlayerSession.get(player), "expected a session")

		expect(Wallet.change(session, 5, "dev")).toEqual({ ok = false, code = "not_ready" })
		expect(changes).toEqual({})
	end)
end)
