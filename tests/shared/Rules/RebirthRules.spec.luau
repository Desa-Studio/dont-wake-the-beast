--!strict
-- Tests for RebirthRules: what each rebirth asks for, when a player can rebirth, what a rebirth
-- resets and keeps, and how many carts the rebirths give (decisions D73 and D74).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local RebirthRules = require(ReplicatedStorage.Shared.Rules.RebirthRules)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

type Profile = Profile.Profile

local NOW = 1765000600

-- A new player's profile with the Speed, the coins and the rebirths given.
local function profileWith(speed: number, coins: number, rebirths: number): Profile
	local profile = ProfileRules.template()
	profile.speed = speed
	profile.coins = coins
	profile.rebirths = rebirths
	return profile
end

-- The profile of the E14 test: ready for the first rebirth, with 12 beasts (one Golden), upgrades,
-- coins on the pen and an Energy Drink running.
local function e14Profile(): Profile
	local profile = profileWith(2500, 20500, 0)
	profile.createdAt = 1764900000
	profile.uncollected = 300
	profile.settledAt = 1765000000
	profile.drinkUntil = 1765000300
	profile.upgrades = { Pen = 2, Feeder = 3, CalmKit = 1, SoftGrip = 2, Cage = 0, Suspension = 0 }
	for index = 1, 12 do
		local mutation = if index == 5 then "Golden" else nil
		table.insert(profile.beasts, { species = "meadow_common", mutation = mutation })
	end
	return profile
end

-- Freezes `value` and every table inside it, so that any write to it throws.
-- Reason: walks a profile as a plain tree of tables.
local function freezeDeep(value: any): any
	for _, inner in value do
		if type(inner) == "table" then
			freezeDeep(inner)
		end
	end
	return table.freeze(value)
end

-- A copy of `value` that shares no table with it.
-- Reason: copies a profile as a plain tree of tables.
local function copyDeep(value: any): any
	local copy = {}
	for key, inner in value do
		copy[key] = if type(inner) == "table" then copyDeep(inner) else inner
	end
	return copy
end

describe("RebirthRules.next", function()
	it("asks for the Speed and the coins of the next rebirth", function()
		expect(RebirthRules.next(0)).toEqual({ Speed = 2000, Coins = 20000, Cart = false })
		expect(RebirthRules.next(#Rebirth.Steps)).toBeNil()
	end)
end)

describe("RebirthRules.canRebirth", function()
	it("refuses without enough Speed, then without enough coins", function()
		expect({ RebirthRules.canRebirth(profileWith(1999, 20000, 0)) }).toEqual({
			false,
			"needs_speed",
		})
		expect({ RebirthRules.canRebirth(profileWith(1999, 19999, 0)) }).toEqual({
			false,
			"needs_speed",
		})
		expect({ RebirthRules.canRebirth(profileWith(2000, 19999, 0)) }).toEqual({
			false,
			"needs_coins",
		})
		expect({ RebirthRules.canRebirth(profileWith(2000, 20000, 0)) }).toEqual({ true })
	end)

	it("refuses once every rebirth is done, whatever the Speed and the coins", function()
		local last = Rebirth.Steps[#Rebirth.Steps]
		local done = profileWith(last.Speed * 10, last.Coins * 10, #Rebirth.Steps)
		expect({ RebirthRules.canRebirth(done) }).toEqual({ false, "max_rebirths" })
		expect({ RebirthRules.canRebirth(profileWith(0, 0, #Rebirth.Steps)) }).toEqual({
			false,
			"max_rebirths",
		})
	end)
end)

describe("RebirthRules.apply", function()
	it("resets Speed, coins, coins on the pen and every upgrade but Pen (E14)", function()
		local before = e14Profile()
		local after = RebirthRules.apply(before, NOW)

		expect(after.speed).toBe(0)
		expect(after.coins).toBe(0)
		expect(after.uncollected).toBe(0)
		expect(after.settledAt).toBe(NOW)
		expect(after.upgrades).toEqual({
			Pen = 2,
			Feeder = 0,
			CalmKit = 0,
			SoftGrip = 0,
			Cage = 0,
			Suspension = 0,
		})
		expect(after.rebirths).toBe(1)
		expect(after.beasts).toEqual(e14Profile().beasts)
		expect(#after.beasts).toBe(12)
		expect(after.beasts[5].mutation).toBe("Golden")
		expect(after.drinkUntil).toBe(1765000300)
		expect(after.createdAt).toBe(1764900000)
	end)

	it("keeps what it does not reset, also a field a later version adds", function()
		local before = e14Profile()
		-- Reason: a field the Profile type does not have yet, as a later version would save it.
		local saved: any = before
		saved.tutorialStep = 3

		-- The whole profile is compared, so a field nobody listed here is kept by default.
		local expected = copyDeep(before)
		expected.speed = 0
		expected.coins = 0
		expected.uncollected = 0
		expected.settledAt = NOW
		expected.upgrades =
			{ Pen = 2, Feeder = 0, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 }
		expected.rebirths = 1

		local after = RebirthRules.apply(before, NOW)
		expect(after).toEqual(expected)
		-- Reason: the field the Profile type does not have.
		expect((after :: any).tutorialStep).toBe(3)
	end)
end)

describe("RebirthRules.apply", function()
	it("returns a new profile and leaves the given one untouched", function()
		local before = freezeDeep(e14Profile())
		local after = RebirthRules.apply(before, NOW)

		expect(before).toEqual(e14Profile())
		expect(after).never.toBe(before)
		expect(after.upgrades).never.toBe(before.upgrades)
		expect(after.beasts).never.toBe(before.beasts)
		expect(after.beasts[1]).never.toBe(before.beasts[1])
	end)

	it("throws for a profile that cannot rebirth", function()
		expect(function()
			RebirthRules.apply(profileWith(1999, 20000, 0), NOW)
		end).toThrow("needs_speed")
		expect(function()
			RebirthRules.apply(profileWith(2000, 19999, 0), NOW)
		end).toThrow("needs_coins")
		expect(function()
			RebirthRules.apply(profileWith(0, 0, #Rebirth.Steps), NOW)
		end).toThrow("max_rebirths")
	end)
end)

describe("RebirthRules.cartsFor", function()
	it("counts one cart for every rebirth with a cart done (D74)", function()
		local counts = {}
		for _, rebirths in { 0, 1, 2, 3, 4, 6 } do
			table.insert(counts, RebirthRules.cartsFor(rebirths))
		end
		expect(counts).toEqual({ 0, 0, 1, 1, 2, 3 })
	end)

	it("gives the first cart on the second rebirth (E15)", function()
		local p1 = profileWith(9000, 150000, 1)
		expect(RebirthRules.cartsFor(p1.rebirths)).toBe(0)
		expect(RebirthRules.cartsFor(RebirthRules.apply(p1, NOW).rebirths)).toBe(1)
	end)
end)

describe("RebirthRules.progress", function()
	it("is the worse of the two parts", function()
		expect(RebirthRules.progress(0, 1000, 20000)).toBe(0.5)
		expect(RebirthRules.progress(0, 2000, 5000)).toBe(0.25)
		expect(RebirthRules.progress(0, 0, 20000)).toBe(0)
	end)

	it("is 1 exactly when the player can rebirth, and never more", function()
		expect(RebirthRules.progress(0, 2000, 20000)).toBe(1)
		expect(RebirthRules.progress(0, 9e9, 9e9)).toBe(1)
		expect(RebirthRules.progress(0, 1999.99, 20000)).toBeLessThan(1)
	end)

	it("is nothing after the last rebirth", function()
		expect(RebirthRules.progress(#Rebirth.Steps, 9e9, 9e9)).toBeNil()
	end)
end)
