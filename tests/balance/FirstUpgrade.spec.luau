--!strict
-- Tests for the balance of a new player: the first upgrade arrives before 3 minutes, the balance
-- never goes below 0 and every next level costs more (decision D65, task R001-T043), and every beast
-- rolls its mutation from the run's one generator (C17 of sprint 3, task R001-T056).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BalanceSim = require(ReplicatedStorage.Tests.balance.BalanceSim)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- The goal of the spec: the first upgrade within 3 minutes of play.
local FIRST_UPGRADE_SECONDS = 180

local OPTIONS: BalanceSim.Options = { seed = 1, plot = 4, seconds = 600 }

describe("BalanceSim", function()
	it("buys the first upgrade before 180 s", function()
		local at = BalanceSim.firstPurchaseAt(BalanceSim.run(OPTIONS))
		expect(at).never.toBeNil()
		expect(at :: number).toBeLessThan(FIRST_UPGRADE_SECONDS)
	end)

	it("pays for the first upgrade with coins collected from delivered beasts", function()
		local events = BalanceSim.run(OPTIONS)
		local seen: { [string]: boolean } = {}
		for _, event in events do
			if event.kind == "bought" then
				break
			end
			seen[event.kind] = true
		end
		expect(seen).toEqual({ delivered = true, collected = true })
	end)

	it("never has a negative balance", function()
		local events = BalanceSim.run(OPTIONS)
		expect(#events).toBeGreaterThan(0)
		for _, event in events do
			expect({ event.at, event.coins >= 0 }).toEqual({ event.at, true })
		end
	end)

	it("never delivers more beasts than the pen holds", function()
		-- Long enough to fill the pen at its last level.
		local events = BalanceSim.run({ seed = 1, plot = 4, seconds = 3000 })
		local penLevel, beasts = 0, 0
		for _, event in events do
			if event.kind == "bought" and string.match(event.detail, "^Pen ") then
				penLevel += 1
			elseif event.kind == "delivered" then
				beasts += 1
				local capacity = UpgradeRules.penCapacity(penLevel)
				expect({ event.at, beasts <= capacity }).toEqual({ event.at, true })
			end
		end
		expect(beasts).toBe(UpgradeRules.penCapacity(penLevel))
	end)

	it("gives the same events for the same seed", function()
		expect(BalanceSim.run(OPTIONS)).toEqual(BalanceSim.run(OPTIONS))
	end)
end)

describe("BalanceSim mutations", function()
	it("rolls each beast's mutation from one generator (C17)", function()
		-- With seed 1 the first roll gives no mutation and the second Golden: a generator made
		-- again for each beast would give both the first roll.
		local delivered = {}
		for _, event in BalanceSim.run(OPTIONS) do
			if event.kind == "delivered" then
				table.insert(delivered, event.detail)
			end
		end
		expect({ delivered[1], delivered[2] }).toEqual({
			"meadow_uncommon",
			"meadow_uncommon Golden",
		})
	end)
end)

describe("Config.Upgrades", function()
	it("pays more for each next level of every upgrade", function()
		-- Reason: Config/Upgrades is a record of the six upgrades; read here by their names.
		local configs = (Upgrades :: any) :: { [string]: Upgrades.UpgradeConfig }
		for _, name in Economy.UpgradeNames do
			local last = 0
			for level = 0, configs[name].MaxLevel - 1 do
				local price = UpgradeRules.price(name, level) :: number
				expect({ name, level, price > last }).toEqual({ name, level, true })
				last = price
			end
		end
	end)
end)
