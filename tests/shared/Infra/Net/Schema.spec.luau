--!strict
-- Tests for Schema: the shape and range checks every client payload goes through first.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Schema = require(ReplicatedStorage.Shared.Infra.Net.Schema)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local NAN = 0 / 0

describe("Schema number checks", function()
	it("rejects NaN, infinity and out-of-range numbers", function()
		local check = Schema.number(0, 10)

		expect(check(0)).toBe(true)
		expect(check(2.5)).toBe(true)
		expect(check(10)).toBe(true)
		expect(check(NAN)).toBe(false)
		expect(check(math.huge)).toBe(false)
		expect(check(-math.huge)).toBe(false)
		expect(check(-0.1)).toBe(false)
		expect(check(10.1)).toBe(false)
		expect(check("5")).toBe(false)
		-- An open bound does not let infinity in.
		expect(Schema.number(0, math.huge)(math.huge)).toBe(false)
	end)

	it("accepts only whole numbers inside the range as int", function()
		local check = Schema.int(1, 3)

		expect(check(1)).toBe(true)
		expect(check(3)).toBe(true)
		expect(check(2.5)).toBe(false)
		expect(check(0)).toBe(false)
		expect(check(4)).toBe(false)
		expect(check(NAN)).toBe(false)
		expect(check(math.huge)).toBe(false)
		expect(check("2")).toBe(false)
	end)
end)

describe("Schema text checks", function()
	it("rejects ids longer than 64 characters or with characters outside %w_-:", function()
		local check = Schema.id()

		expect(check("beast_01-A:b")).toBe(true)
		expect(check(string.rep("a", 64))).toBe(true)
		expect(check(string.rep("a", 65))).toBe(false)
		expect(check("")).toBe(false)
		expect(check("has space")).toBe(false)
		expect(check("semi;colon")).toBe(false)
		expect(check("ñandú")).toBe(false)
		expect(check("line\nbreak")).toBe(false)
		expect(check(42)).toBe(false)
		expect(check(nil)).toBe(false)
	end)

	it("limits an id to the length it is given", function()
		local check = Schema.id(8)

		expect(check("12345678")).toBe(true)
		expect(check("123456789")).toBe(false)
	end)

	it("accepts as opId only an id of 64 characters or fewer", function()
		expect(Schema.opId("6f1c2a9e-0b7d-4c1e-9a55-2f0e8d3b7a10")).toBe(true)
		expect(Schema.opId(string.rep("a", 65))).toBe(false)
		expect(Schema.opId("op 1")).toBe(false)
		expect(Schema.opId(7)).toBe(false)
		expect(Schema.opId(nil)).toBe(false)
	end)

	it("accepts only the listed strings as enum", function()
		local check = Schema.enum({ "left", "right" })

		expect(check("left")).toBe(true)
		expect(check("right")).toBe(true)
		expect(check("up")).toBe(false)
		expect(check(1)).toBe(false)
	end)
end)

describe("Schema bool and optional checks", function()
	it("accepts only true and false as bool", function()
		local check = Schema.bool()

		expect(check(true)).toBe(true)
		expect(check(false)).toBe(true)
		expect(check(1)).toBe(false)
		expect(check("true")).toBe(false)
		expect(check(nil)).toBe(false)
	end)

	it("lets optional pass a missing value and still checks a present one", function()
		local check = Schema.optional(Schema.int(1, 3))

		expect(check(nil)).toBe(true)
		expect(check(2)).toBe(true)
		expect(check(9)).toBe(false)
	end)
end)

describe("Schema.check", function()
	local fields = {
		beastId = Schema.id(),
		amount = Schema.int(1, 10),
		fast = Schema.optional(Schema.bool()),
	}

	it("accepts a payload whose fields all pass", function()
		-- The parentheses keep the first result only: expect takes one argument.
		expect((Schema.check(fields, { beastId = "b1", amount = 3 }))).toBe(true)
		expect((Schema.check(fields, { beastId = "b1", amount = 3, fast = true }))).toBe(true)
		expect((Schema.check({}, {}))).toBe(true)
	end)

	it("rejects a payload with a key the schema does not declare", function()
		local ok, field = Schema.check(fields, { beastId = "b1", amount = 3, coins = 999 })

		expect(ok).toBe(false)
		expect(field).toBe("coins")
	end)

	it("rejects a payload with a key that is not a string", function()
		local ok, field = Schema.check({}, { "positional" })

		expect(ok).toBe(false)
		expect(field).toBe("1")
	end)

	it("names the bad field", function()
		local ok, field = Schema.check(fields, { beastId = "b1", amount = 11 })

		expect(ok).toBe(false)
		expect(field).toBe("amount")
	end)

	it("names a required field that is missing", function()
		local ok, field = Schema.check(fields, { amount = 3 })

		expect(ok).toBe(false)
		expect(field).toBe("beastId")
	end)

	it("rejects a payload that is not a table", function()
		expect((Schema.check({}, nil))).toBe(false)
		expect((Schema.check({}, "beastId"))).toBe(false)
		expect((Schema.check({}, 7))).toBe(false)
	end)
end)

describe("Schema.check of a payload that needs one field", function()
	local optional = {
		sound = Schema.optional(Schema.bool()),
		music = Schema.optional(Schema.bool()),
	}

	it("refuses an empty payload only when it is asked to", function()
		expect((Schema.check(optional, {}))).toBe(true)
		expect((Schema.check(optional, {}, true))).toBe(false)
		expect((Schema.check(optional, { sound = false }, true))).toBe(true)
	end)

	it("still names the bad field", function()
		local ok, field = Schema.check(optional, { sound = false, music = 1 }, true)

		expect(ok).toBe(false)
		expect(field).toBe("music")
	end)
end)
