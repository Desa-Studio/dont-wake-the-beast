--!strict
-- Tests for Tips (spec 010, S): the useful line under the hush of the first cover, in the language of who reads it.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local Tips = require(ReplicatedFirst.First.Tips)

describe("Tips", function()
	it("speaks the language of the player, wherever they are from", function()
		expect(Tips.of("en-us", 0)).toBe("Walk, don't run!")
		for _, locale in { "es-es", "es-mx", "ES_mx", "es" } do
			expect(Tips.of(locale, 0)).toBe("¡Camina, no corras!")
		end
		expect(Tips.of("pt-br", 0)).toBe("Ande, não corra!")
	end)

	it("speaks English to everybody else", function()
		for _, locale in { "", "fr-fr", "est-ee" } do
			expect(Tips.of(locale, 0)).toBe("Walk, don't run!")
		end
	end)

	it("says another one for each share of the chance, up to the last", function()
		local many = #Tips.List
		expect(many).toBeGreaterThanOrEqual(4)
		local said: { [string]: boolean } = {}
		for index = 1, many do
			local tip = Tips.of("en-us", (index - 0.5) / many)
			expect(said[tip]).toBeNil()
			said[tip] = true
		end
		expect(Tips.of("en-us", 1)).toBe(Tips.List[many].en)
	end)
end)
