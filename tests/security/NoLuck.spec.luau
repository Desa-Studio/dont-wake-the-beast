--!strict
-- Tests for what a purchase gives (invariant 7): always the same, with coins or with Robux. Servers
-- with other seeds, and other random numbers, sell the same things to the same player.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local Biome = require(ReplicatedStorage.Shared.Types.Biome)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local RebirthSteps = require(ReplicatedStorage.Tests.server.Services.RebirthSteps)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)
local ShopSteps = require(ReplicatedStorage.Tests.server.Services.Shop.ShopSteps)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local BUYER = 8000000001
-- One server for each seed from 1 to this one.
local SEEDS = 12
-- How long the pen makes coins after a pass, more than Auto Collect takes to come round.
local PASS_SECONDS = 10
-- The steps of the Speed ladder, each of which needs the one before.
local LADDER: { string } = {
	"SpeedX2",
	"SpeedX4",
	"SpeedX8",
	"SpeedX16",
	"SpeedX32",
	"SpeedX64",
	"SpeedX128",
	"SpeedX256",
}

-- Every product, the ladder first and in its order.
local function productsInOrder(): { string }
	local keys = table.clone(LADDER)
	local others = {}
	for key in Shop.Products do
		if not table.find(keys, key) then
			table.insert(others, key)
		end
	end
	table.sort(others)
	return table.move(others, 1, #others, #keys + 1, keys)
end

-- What the buyer has after `buy`, in a new server whose random numbers come from `seed`.
local function after(
	seed: number,
	buy: (h: ServerHarness.Harness, session: Context.Session) -> ()
): unknown
	jest.resetModules()
	local h = ServerHarness.boot({ seed = seed })
	-- The shop only reads the passes that were for sale when the player came.
	for key in Shop.Passes do
		h.marketplace:sell(key)
	end
	local _, session = PenSteps.seeded(h, BUYER, {
		coins = 1e9,
		rebirths = 2,
		cartBroken = true,
		beasts = PenSteps.beasts(3, "meadow_rare"),
	})
	buy(h, session)
	local has = RebirthSteps.copy({
		profile = session.profile,
		calm = h.ctx.Trip.calmChargesOf(session),
		uncollected = h.ctx.Pen.uncollectedOf(session),
	})
	ServerHarness.destroy(h)
	return has
end

-- Has a server of each seed sell the same, and expects the same buyer after it, who got something that
-- one who only did `without` has not.
local function expectNoLuck(
	buy: (h: ServerHarness.Harness, session: Context.Session) -> (),
	without: ((h: ServerHarness.Harness, session: Context.Session) -> ())?
)
	local first = after(1, buy)
	expect(first).never.toEqual(after(1, without or function() end))
	for seed = 2, SEEDS do
		expect(after(seed, buy)).toEqual(first)
	end
end

describe("What coins buy", function()
	it(
		"is the same whatever the luck: every upgrade, the drink, the repair and the biomes",
		function()
			expectNoLuck(function(h, session)
				local function pay(action: string, args: { [string]: unknown })
					h.clock:advance(1)
					expect({ action, ServerHarness.act(h, session, action, args).ok }).toEqual({
						action,
						true,
					})
				end
				-- Reason: the config has a field per upgrade; walked here by name.
				for name in Upgrades :: any do
					pay("BuyUpgrade", { name = name })
				end
				pay("BuyEnergyDrink", {})
				pay("CartRepair", {})
				-- All but the first, which is everybody's.
				for index = 2, #Biome.Names do
					pay("BuyBiome", { name = Biome.Names[index] })
				end
			end)
		end
	)
end)

describe("What Robux buy", function()
	it("is the same whatever the luck: every product", function()
		expectNoLuck(function(h, session)
			local keys = productsInOrder()
			-- A step the player already has, which pays coins.
			table.insert(keys, LADDER[1])
			for index, key in keys do
				-- Reason: the keys of Config/Shop.Products are the ProductKey ones, as Validate checks.
				h.marketplace:receipt(session.userId, key :: any, `r{index}`)
				ServerHarness.run(h, 1)
			end
			expect(#assert(session.profile).purchaseIds).toBe(#keys)
		end)
	end)

	for key in Shop.Passes do
		it(`is the same whatever the luck: the pass {key}`, function()
			local function wait(h: ServerHarness.Harness)
				ServerHarness.run(h, PASS_SECONDS)
			end
			expectNoLuck(function(h, session)
				-- Reason: the keys of Config/Shop.Passes are the PassKey ones, as Validate checks.
				h.marketplace:own(session.userId, key :: any, true)
				ShopSteps.purchasePass(h, session, key :: any)
				wait(h)
				expect(h.ctx.Shop.hasPass(session, key :: any)).toBe(true)
			end, wait)
		end)
	end
end)
