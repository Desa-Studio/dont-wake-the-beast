--!strict
-- Tests for CodeRules (spec 007, I1-T2). The codes here are made up for the tests and exist nowhere else.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Codes)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local CodeRules = require(ReplicatedStorage.Shared.Rules.CodeRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local NOW = 1765000000
local LATER = NOW + 86400

-- The book of `raw`, which has to be right.
local function bookOf(raw: { [string]: any })
	local book, problems = CodeRules.read(raw, NOW)
	expect(problems).toEqual({})
	return book
end

describe("CodeRules.normalize", function()
	it("reads a code however it is typed", function()
		for _, typed in { "FAKEONE", "fakeone", " Fake One ", "FAKE-ONE" } do
			expect({ typed, CodeRules.normalize(typed) }).toEqual({ typed, "FAKEONE" })
		end
	end)

	it("refuses what is no code", function()
		local bad = { "", "      ", "FAKE", "FAKE_ONE", "FAKEÑONE", "<b>FAKE</b>", "FAKE\0ONE" }
		table.insert(bad, string.rep("A", Config.MaxLength + 1))
		table.insert(bad, string.rep("A", 100000))
		for _, typed in bad do
			expect({ #typed, CodeRules.normalize(typed) }).toEqual({ #typed, nil })
		end
	end)
end)

describe("CodeRules.read", function()
	it("reads an entry, with what it leaves out as 0", function()
		expect(bookOf({ ["fake one"] = { share = 1, endsAt = LATER } })).toEqual({
			FAKEONE = { share = 1, chances = 0, startsAt = 0, endsAt = LATER },
		})
		expect(bookOf(nil :: any)).toEqual({})
	end)

	it("leaves out each broken entry, keeps the rest and never says the code", function()
		local broken: { any } = {
			"coins",
			{ endsAt = LATER },
			{ share = 1 },
			{ share = 1, endsAt = "tomorrow" },
			{ share = 1, endsAt = 0 / 0 },
			{ share = 1, startsAt = LATER, endsAt = NOW },
			{ share = 0.5, endsAt = LATER },
			{ share = -1, endsAt = LATER },
			{ share = Config.MaxShare + 1, endsAt = LATER },
			{ share = 0 / 0, endsAt = LATER },
			{ share = "1", endsAt = LATER },
			{ chances = Config.MaxChances + 1, endsAt = LATER },
		}
		for index, entry in broken do
			local raw = { FAKEBAD = entry, FAKEGOOD = { chances = 1, endsAt = LATER } }
			local book, problems = CodeRules.read(raw, NOW)
			expect({ index, book.FAKEBAD, book.FAKEGOOD ~= nil }).toEqual({ index, nil, true })
			expect({ index, #problems }).toEqual({ index, 1 })
			expect(string.find(problems[1], "FAKE")).toBeNil()
		end
	end)

	it("leaves out a name that nobody could type", function()
		local book, problems = CodeRules.read({ AB = { share = 1, endsAt = LATER } }, NOW)
		expect(book).toEqual({})
		expect(#problems).toBe(1)
	end)

	it("survives a config that is not an object", function()
		for _, raw in { "text", 7, true } :: { any } do
			local book, problems = CodeRules.read(raw, NOW)
			expect({ raw, book, #problems }).toEqual({ raw, {}, 1 })
		end
	end)
end)

describe("CodeRules.read and the limits of the config", function()
	it("never lets the codes of one moment pay more than MaxShare", function()
		local raw = {}
		for index = 1, Config.MaxShare + 2 do
			raw[`FAKECODE{index}`] = { share = 1, endsAt = LATER }
		end
		raw.AFAKEOLD = { share = Config.MaxShare, endsAt = NOW - 1 }
		local book, problems = CodeRules.read(raw, NOW)
		local share = 0
		for _, entry in book do
			share += if entry.endsAt > NOW then entry.share else 0
		end
		expect(share).toBe(Config.MaxShare)
		expect(#problems).toBe(2)
	end)
end)

describe("CodeRules.read and the codes of other weeks", function()
	it("counts together only the codes that work at the same time", function()
		local all = Config.MaxShare
		-- One after the other, whatever their order in the alphabet.
		local book = bookOf({
			FAKETHIRD = { share = all, startsAt = NOW + 20, endsAt = NOW + 30 },
			FAKEFIRST = { share = all, endsAt = NOW + 10 },
			FAKESECOND = { share = all, startsAt = NOW + 10, endsAt = NOW + 20 },
		})
		expect(book.FAKETHIRD ~= nil and book.FAKEFIRST ~= nil and book.FAKESECOND ~= nil).toBe(
			true
		)
	end)

	it("finds the moment when a long code meets a later one", function()
		local book, problems = CodeRules.read({
			AFAKELATER = { share = Config.MaxShare, startsAt = NOW + 50, endsAt = NOW + 60 },
			BFAKELONG = { share = 1, endsAt = NOW + 100 },
			CFAKENOW = { share = Config.MaxShare, endsAt = NOW + 40 },
		}, NOW)
		expect(#problems).toBe(1)
		expect(book.BFAKELONG).toBe(nil)
		expect(book.CFAKENOW).never.toBe(nil)
	end)
end)

describe("CodeRules.read and how many codes", function()
	it("reads MaxCodes at most", function()
		local raw = {}
		for index = 1, Config.MaxCodes + 5 do
			raw[`FAKECODE{index}`] = { chances = 1, endsAt = LATER }
		end
		local book, problems = CodeRules.read(raw, NOW)
		local count = 0
		for _ in book do
			count += 1
		end
		expect({ count, #problems }).toEqual({ Config.MaxCodes, 5 })
	end)
end)

describe("CodeRules.refusalOf", function()
	local book = bookOf({
		FAKENOW = { share = 1, endsAt = LATER },
		FAKESOON = { share = 1, startsAt = NOW + 60, endsAt = LATER },
		FAKEOLD = { share = 1, endsAt = NOW },
	})

	it("takes a code from its start until its end, once", function()
		expect(CodeRules.refusalOf(book, "FAKENOW", {}, NOW)).toBeNil()
		expect(CodeRules.refusalOf(book, "FAKENOW", {}, LATER - 1)).toBeNil()
		expect(CodeRules.refusalOf(book, "FAKENOW", {}, LATER)).toBe("expired")
		expect(CodeRules.refusalOf(book, "FAKENOW", { "FAKENOW" }, NOW)).toBe("already_redeemed")
		expect(CodeRules.refusalOf(book, "FAKEOLD", {}, NOW)).toBe("expired")
	end)

	it("answers the same for one that has not started and one that does not exist", function()
		expect(CodeRules.refusalOf(book, "FAKESOON", {}, NOW)).toBe("unknown_code")
		expect(CodeRules.refusalOf(book, "FAKENONE", {}, NOW)).toBe("unknown_code")
		expect(CodeRules.refusalOf(book, "FAKESOON", {}, NOW + 60)).toBeNil()
	end)
end)

describe("CodeRules.giftOf", function()
	it("pays hundredths of the next rebirth, and of the last one once all are done", function()
		local entry = { share = 2, chances = 1, startsAt = 0, endsAt = LATER }
		for index, step in Rebirth.Steps do
			expect(CodeRules.giftOf(entry, index - 1)).toEqual({
				coins = math.floor(step.Coins * 0.02),
				chances = 1,
			})
		end
		local last = Rebirth.Steps[#Rebirth.Steps]
		expect(CodeRules.giftOf(entry, #Rebirth.Steps).coins).toBe(math.floor(last.Coins * 0.02))
	end)
end)

describe("CodeRules.remember", function()
	it("adds the code and never forgets one that still works", function()
		local book = bookOf({ FAKENOW = { share = 1, endsAt = LATER } })
		local redeemed = { "FAKENOW" }
		for index = 1, Config.MaxRemembered * 2 do
			local before = table.clone(redeemed)
			local after = CodeRules.remember(redeemed, `FAKEOLD{index}`, book)
			expect(redeemed).toEqual(before)
			redeemed = after
		end
		expect(#redeemed).toBe(Config.MaxRemembered)
		expect(table.find(redeemed, "FAKENOW")).toBe(1)
		expect(redeemed[#redeemed]).toBe(`FAKEOLD{Config.MaxRemembered * 2}`)
	end)

	it("has room for every code there may be", function()
		expect(Config.MaxCodes).toBeLessThan(Config.MaxRemembered)
	end)
end)
