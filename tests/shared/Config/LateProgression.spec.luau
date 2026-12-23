--!strict
-- Tests for the last stretch of the progress: rebirths 7 to 10 and treadmill levels 7 to 10
-- (decisions D72 and D73), and a game that ends cleanly with or without them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local ValidateProgress = require(ReplicatedStorage.Shared.Config.ValidateProgress)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local RebirthRules = require(ReplicatedStorage.Shared.Rules.RebirthRules)
local TreadmillRules = require(ReplicatedStorage.Shared.Rules.TreadmillRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- Rebirths 7 to 10 of plan-s4.md, the ninth with the Speed of D82 and the tenth with that of D117: the
-- Speed, the coins and whether each gives a cart.
local LATE_STEPS = table.freeze({
	table.freeze({ Speed = 220000, Coins = 25000000, Cart = false }),
	table.freeze({ Speed = 350000, Coins = 60000000, Cart = true }),
	table.freeze({ Speed = 600000, Coins = 140000000, Cart = false }),
	table.freeze({ Speed = 1250000, Coins = 320000000, Cart = true }),
})
-- Treadmill levels 7 to 10 of plan-s4.md.
local LATE_LEVELS = table.freeze({
	table.freeze({ SpeedPerSecond = 90, DrinkPrice = 6000000 }),
	table.freeze({ SpeedPerSecond = 135, DrinkPrice = 14000000 }),
	table.freeze({ SpeedPerSecond = 200, DrinkPrice = 32000000 }),
	table.freeze({ SpeedPerSecond = 300, DrinkPrice = 80000000 }),
})
-- The rebirths and the treadmill levels of the game without this stretch.
local EARLY_REBIRTHS = 6

-- Reason: the copies are plain tables a test cuts short, as a build without these rows would be.
type Loose = { [any]: any }

-- Returns a copy of `config` that shares no table with it.
local function copy(config: Loose): Loose
	local out = {}
	for key, value in config do
		out[key] = if type(value) == "table" then copy(value) else value
	end
	return out
end

describe("Late progression", function()
	it("has ten rebirths, with carts on the eighth and the tenth", function()
		expect(#Rebirth.Steps).toBe(10)
		for offset, step in LATE_STEPS do
			expect(RebirthRules.next(EARLY_REBIRTHS + offset - 1)).toEqual(step)
		end
		expect(RebirthRules.cartsFor(7)).toBe(3)
		expect(RebirthRules.cartsFor(8)).toBe(4)
		expect(RebirthRules.cartsFor(10)).toBe(5)
	end)

	it("has eleven treadmill levels, up to 300 Speed a second", function()
		expect(#Treadmill.Levels).toBe(11)
		for offset, level in LATE_LEVELS do
			local index = EARLY_REBIRTHS + offset
			expect(TreadmillRules.gainPerSecond(index, 1, false, false)).toBe(level.SpeedPerSecond)
			expect(TreadmillRules.drinkPrice(index)).toBe(level.DrinkPrice)
		end
	end)

	it("ends the game at the tenth rebirth", function()
		local ninth = ProfileRules.template()
		ninth.rebirths = 9
		ninth.speed = 1250000
		ninth.coins = 320000000
		expect({ RebirthRules.canRebirth(ninth) }).toEqual({ true })

		local tenth = RebirthRules.apply(ninth, 1765000000)
		expect(tenth.rebirths).toBe(10)
		expect(RebirthRules.next(10)).toBeNil()
		expect({ RebirthRules.canRebirth(tenth) }).toEqual({ false, "max_rebirths" })
	end)

	it("still validates without this stretch, ending at the sixth rebirth", function()
		-- Reason: the frozen configs are read as plain tables to copy them.
		local rebirth = copy(Rebirth :: any)
		local treadmill = copy(Treadmill :: any)
		while #rebirth.Steps > EARLY_REBIRTHS do
			table.remove(rebirth.Steps)
		end
		while #treadmill.Levels > EARLY_REBIRTHS + 1 do
			table.remove(treadmill.Levels)
		end

		-- Reason: the cut copies stand in for the config types on purpose.
		expect(ValidateProgress.treadmill(treadmill :: any)).toEqual({})
		expect(ValidateProgress.rebirth(rebirth :: any, treadmill :: any)).toEqual({})
	end)
end)
