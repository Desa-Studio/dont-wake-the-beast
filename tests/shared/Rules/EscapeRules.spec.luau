--!strict
-- Tests for EscapeRules: which cargo is worth an escape window, and how many each trip has.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local EscapeRules = require(ReplicatedStorage.Shared.Rules.EscapeRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

type Cargo = EscapeRules.Cargo

describe("EscapeRules", function()
	it("opens for a Rare, an Epic and a Legendary", function()
		expect(EscapeRules.opensWindow({ { species = "meadow_rare" } }, false)).toBe(true)
		expect(EscapeRules.opensWindow({ { species = "swamp_epic" } }, false)).toBe(true)
		expect(EscapeRules.opensWindow({ { species = "canyon_legendary" } }, false)).toBe(true)
	end)

	it("opens for a mutated Common", function()
		local cargo: Cargo = { { species = "meadow_common", mutation = "Golden" } }
		expect(EscapeRules.opensWindow(cargo, false)).toBe(true)
	end)

	it("does not open for a plain Common and Uncommon", function()
		local cargo: Cargo = { { species = "meadow_common" }, { species = "meadow_uncommon" } }
		expect(EscapeRules.opensWindow(cargo, false)).toBe(false)
	end)

	it("does not open for no cargo", function()
		expect(EscapeRules.opensWindow({}, false)).toBe(false)
	end)

	it("does not open twice in a trip", function()
		local cargo: Cargo = { { species = "meadow_epic" } }
		expect(EscapeRules.isValuable(cargo)).toBe(true)
		expect(EscapeRules.opensWindow(cargo, true)).toBe(false)
	end)

	it("opens when any beast of a cart is valuable", function()
		local cargo: Cargo = { { species = "meadow_common" }, { species = "meadow_rare" } }
		expect(EscapeRules.opensWindow(cargo, false)).toBe(true)
	end)
end)
