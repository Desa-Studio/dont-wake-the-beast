--!strict
-- Tests for Upgrades: buying the next level of an upgrade with coins (decision D65). The server
-- works out the price, charges it through Wallet, raises the level, settles the pen at the old
-- rate and saves; a refusal changes nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local UpgradesConfig = require(ReplicatedStorage.Shared.Config.Upgrades)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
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
local COMMON = "meadow_common"
-- Long enough for PlayerStateSync to send again to the same player.
local SEND_SECONDS = 0.1

local h: ServerHarness.Harness
local Wallet: Context.WalletService
-- Every purchase UpgradeBought reported, as "<name> <level>".
local bought: { string }
-- Every balance CoinsChanged reported.
local balances: { number }

-- The levels of a profile with no upgrade but those of `levels`.
local function levels(fields: { [string]: number }): { [string]: number }
	local all: { [string]: number } = {}
	for _, name in Economy.UpgradeNames do
		all[name] = fields[name] or 0
	end
	return all
end

-- Sends BuyUpgrade for `name`, and lets what it published reach the client.
local function buy(session: Session, name: Economy.UpgradeName): Context.ActionResult
	local result = ServerHarness.act(h, session, "BuyUpgrade", { name = name })
	ServerHarness.step(h, SEND_SECONDS)
	return result
end

-- The coins on the pen of `player` now, as its client draws them.
local function onPen(player: Player): number
	return EconomyRules.accrued(PenSteps.uncollected(h, player), h.clock:now())
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	h = ServerHarness.boot()
	Wallet = h.ctx.Wallet
	bought, balances = {}, {}
	h.ctx.Upgrades.UpgradeBought:Connect(function(_session: Session, name: string, level: number)
		table.insert(bought, `{name} {level}`)
	end)
	Wallet.CoinsChanged:Connect(
		function(_session: Session, _delta: number, _reason, balance: number)
			table.insert(balances, balance)
		end
	)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Upgrades on load", function()
	it("tells the client the level of every upgrade once the session is ready", function()
		local player = PenSteps.seeded(h, A, { upgrades = levels({ Feeder = 2 }) })

		expect(ServerHarness.lastState(h, player, "upgrades")).toEqual(levels({ Feeder = 2 }))
	end)
end)

describe("Upgrades.buy", function()
	it(
		"buys Feeder with 100 coins: level 1, balance 0, saved and the pen makes 10% more",
		function()
			local player, session =
				PenSteps.seeded(h, A, { coins = 100, beasts = PenSteps.beasts(3, COMMON) })

			expect(buy(session, "Feeder")).toEqual({ ok = true, value = 1 })

			expect(Wallet.balanceOf(session)).toBe(0)
			expect(h.ctx.Upgrades.levelOf(session, "Feeder")).toBe(1)
			expect(ServerHarness.lastState(h, player, "upgrades")).toEqual(levels({ Feeder = 1 }))
			expect(bought).toEqual({ "Feeder 1" })
			local saved = PenSteps.saved(h, A)
			expect({ saved.coins, saved.upgrades.Feeder }).toEqual({ 0, 1 })
			expect(h.ctx.Pen.rateOf(session)).toBeCloseTo(3.3)
		end
	)

	it("counts the coins made before a Feeder at the old rate", function()
		local player, session =
			PenSteps.seeded(h, A, { coins = 100, beasts = PenSteps.beasts(3, COMMON) })
		local start = PenSteps.uncollected(h, player)
		ServerHarness.run(h, start.at + 100 - h.clock:now())

		buy(session, "Feeder")
		ServerHarness.run(h, start.at + 200 - h.clock:now())

		expect(onPen(player)).toBeCloseTo(300 + 330, 3)
	end)
end)

describe("Upgrades.buy refused or repeated", function()
	it("refuses no_coins, max_level and needs_cart, and changes nothing", function()
		local upgrades = levels({ SoftGrip = 5 })
		local player, session = PenSteps.seeded(h, A, { coins = 99, upgrades = upgrades })
		local saveSoon = jest.spyOn(h.ctx.Persistence, "saveSoon")

		expect(buy(session, "SoftGrip")).toEqual({ ok = false, code = "max_level" })
		expect(buy(session, "Feeder")).toEqual({ ok = false, code = "no_coins" })
		expect(buy(session, "Cage")).toEqual({ ok = false, code = "needs_cart" })

		expect(Wallet.balanceOf(session)).toBe(99)
		expect(ServerHarness.lastState(h, player, "upgrades")).toEqual(upgrades)
		expect({ #bought, #balances }).toEqual({ 0, 0 })
		expect(saveSoon).never.toHaveBeenCalled()
	end)

	it(
		"two buys with coins for one: the second is no_coins and the balance never goes below 0",
		function()
			local _, session = PenSteps.seeded(h, A, { coins = 150 })

			local first =
				h.ctx.NetRouter.dispatch(session, "BuyUpgrade", { name = "Feeder" }, "op-a")
			local second =
				h.ctx.NetRouter.dispatch(session, "BuyUpgrade", { name = "Feeder" }, "op-b")

			expect({ first, second }).toEqual({
				{ ok = true, value = 1 },
				{ ok = false, code = "no_coins" },
			})
			expect(Wallet.balanceOf(session)).toBe(50)
			expect(balances).toEqual({ 50 })
			expect(h.ctx.Upgrades.levelOf(session, "Feeder")).toBe(1)
		end
	)

	it("the same BuyUpgrade twice with one opId buys once", function()
		local _, session = PenSteps.seeded(h, A, { coins = 1000 })

		local first, again = PenSteps.dispatchTwice(h, session, "BuyUpgrade", { name = "Feeder" })

		expect({ first, again }).toEqual({ { ok = true, value = 1 }, { ok = true, value = 1 } })
		expect(Wallet.balanceOf(session)).toBe(900)
		expect(h.ctx.Upgrades.levelOf(session, "Feeder")).toBe(1)
		expect(bought).toEqual({ "Feeder 1" })
	end)
end)

describe("Upgrades with a cart", function()
	it("sells Cage and Suspension to a player with a cart", function()
		local _, session = PenSteps.seeded(h, A, { coins = 3500, rebirths = 2 })

		expect(buy(session, "Cage")).toEqual({ ok = true, value = 1 })
		expect(buy(session, "Suspension")).toEqual({ ok = true, value = 1 })

		expect(Wallet.balanceOf(session)).toBe(0)
		expect(bought).toEqual({ "Cage 1", "Suspension 1" })
	end)

	it("a purchase whose pen rate throws changes nothing", function()
		local _, session = PenSteps.seeded(h, A, { coins = 100 })
		-- Seeded after the load, past the validation: a species the registry does not have.
		assert(session.profile, "expected a profile").beasts = { { species = "missing_species" } }

		expect(buy(session, "Feeder")).toEqual({ ok = false, code = "server_error" })

		expect(Wallet.balanceOf(session)).toBe(100)
		expect(h.ctx.Upgrades.levelOf(session, "Feeder")).toBe(0)
		expect({ #bought, #balances }).toEqual({ 0, 0 })
	end)
end)

describe("The upgrades of the game", function()
	-- The names of `record`, in order.
	local function namesOf(record: { [string]: unknown }): { string }
		local names = {}
		for name in record do
			table.insert(names, name)
		end
		table.sort(names)
		return names
	end

	it("knows every upgrade in every list", function()
		-- Upgrades.restore walks UpgradeNames: one missing there would keep its level in a rebirth, and
		-- one missing in the config or in the profile would stop the rebirth.
		local listed = table.clone(Economy.UpgradeNames) :: { string }
		table.sort(listed)

		-- Reason: both are records with a field per upgrade; read here by their names.
		expect(namesOf(UpgradesConfig :: any)).toEqual(listed)
		expect(namesOf(ProfileRules.template().upgrades :: any)).toEqual(listed)
	end)

	it("restores every upgrade that a profile holds", function()
		local held, wanted: { [string]: number } = {}, {}
		for _, name in namesOf(ProfileRules.template().upgrades :: any) do
			held[name], wanted[name] = 1, 2
		end
		local _, session = PenSteps.seeded(h, A, { upgrades = held })

		-- Reason: the levels are built by the names of the template.
		h.ctx.Upgrades.restore(session, wanted :: any)

		expect(assert(session.profile, "expected a profile").upgrades).toEqual(wanted)
	end)
end)

describe("Upgrades and the pen", function()
	it("a Pen bought lets the beast waiting on a full pen in", function()
		local player, session =
			PenSteps.seeded(h, A, { coins = 400, beasts = PenSteps.beasts(10, COMMON) })
		PenSteps.carryHome(h, player, session)
		expect(ServerHarness.lastState(h, player, "fullPen")).toEqual({ species = COMMON })

		expect(buy(session, "Pen")).toEqual({ ok = true, value = 1 })
		ServerHarness.run(h, 0.2)

		expect(h.ctx.Trip.cargoOf(session)).toEqual({})
		expect(#h.ctx.Pen.entriesOf(session)).toBe(11)
		expect(ServerHarness.lastState(h, player, "penCapacity")).toBe(15)
		expect(h.ctx.Pen.capacityOf(session)).toBe(15)
	end)
end)

describe("Upgrades and Calm", function()
	it("a player who has Calm Kit 2 starts with 4 charges", function()
		local player, session = PenSteps.seeded(h, A, { upgrades = levels({ CalmKit = 2 }) })

		expect(h.ctx.Trip.calmChargesOf(session)).toBe(4)
		expect(ServerHarness.lastState(h, player, "calmCharges")).toBe(4)
	end)

	it("Calm Kit gives one more charge at once, and the refill fills to the new maximum", function()
		local player, session = PenSteps.seeded(h, A, { coins = 150 })
		buy(session, "CalmKit")
		expect(h.ctx.Trip.calmChargesOf(session)).toBe(3)
		expect(ServerHarness.lastState(h, player, "calmCharges")).toBe(3)

		PenSteps.carry(h, player, session)
		local view = h.ctx.Trip.metersOf(session)[1]
		ServerHarness.run(h, (SleepRules.meterAt(view, h.clock:now()) - 50) / view.rate)
		expect(ServerHarness.act(h, session, "CalmStart", {}).ok).toBe(true)
		ServerHarness.run(h, 2.2)
		expect(h.ctx.Trip.calmChargesOf(session)).toBe(2)

		PenSteps.home(h, player, session)
		expect(h.ctx.Trip.calmChargesOf(session)).toBe(3)
	end)
end)
