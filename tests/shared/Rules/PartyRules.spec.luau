--!strict
-- Tests for PartyRules (J3-T2 of spec 007): how much of a party a delivery is: what it adds to the pen, which
-- of its beasts is told and whether it is the first of its kind.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local PartyRules = require(ReplicatedStorage.Shared.Rules.PartyRules)
local Collection = require(ReplicatedStorage.Shared.Types.Collection)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

type PenEntry = Economy.PenEntry

local NONE: Collection.Obtained = {}
local COMMON: PenEntry = { species = "meadow_common" }
local RARE: PenEntry = { species = "meadow_rare" }
local EPIC: PenEntry = { species = "meadow_epic" }
local SHADOW: PenEntry = { species = "meadow_common", mutation = "Shadow" }

-- The party of who brings `entries` to a pen that already holds `held`, with `feeder` levels of Feeder and
-- the passes of `bonus`.
local function partyOf(
	entries: { PenEntry },
	held: { PenEntry }?,
	had: Collection.Obtained?,
	feeder: number?,
	bonus: number?
): PartyRules.Party
	local pen = table.clone(held or {})
	table.move(entries, 1, #entries, #pen + 1, pen)
	local rate = EconomyRules.rate(pen, feeder or 0, bonus or 1)
	return assert(PartyRules.of(entries, pen, rate, had or NONE), "expected a party")
end

describe("PartyRules.of", function()
	it("says what the beast adds, with its size and its mutation", function()
		expect(partyOf({ COMMON }).coins).toBeCloseTo(1)
		expect(partyOf({ { species = "meadow_rare", size = "Large" } }).coins).toBeCloseTo(12)
		expect(partyOf({ { species = "meadow_rare", mutation = "Golden" } }).coins).toBeCloseTo(16)
	end)

	it("counts the Feeder and the passes, as the pen does", function()
		local held = { COMMON, EPIC }
		local before = EconomyRules.rate(held, 3, 2)
		local party = partyOf({ RARE }, held, nil, 3, 2)
		local after = EconomyRules.rate({ COMMON, EPIC, RARE }, 3, 2)
		expect(party.coins).toBeCloseTo(after - before)
	end)

	it("adds up a full cart and tells its best beast alone", function()
		local party = partyOf({ COMMON, RARE, COMMON })
		expect(party.best).toEqual(RARE)
		expect(party.coins).toBeCloseTo(8)
		expect(party.total).toBeCloseTo(10)
	end)

	it("is nothing without a beast or without a pen that makes coins", function()
		expect(PartyRules.of({}, { COMMON }, 1, NONE)).toBeNil()
		expect(PartyRules.of({ COMMON }, {}, 0, NONE)).toBeNil()
	end)
end)

describe("PartyRules.of the first time", function()
	it("is a premiere for each Epic and Legendary species, and for no other", function()
		expect(partyOf({ EPIC }).isPremiere).toBe(true)
		expect(partyOf({ { species = "meadow_legendary" } }).isPremiere).toBe(true)
		expect(partyOf({ RARE }).isPremiere).toBe(false)
		expect(partyOf({ COMMON }).isPremiere).toBe(false)
	end)

	it("is not one the second time, whatever its size or its Golden coat", function()
		local had = { meadow_epic = { Normal = true } }
		expect(partyOf({ EPIC }, nil, had).isPremiere).toBe(false)
		local large: PenEntry = { species = "meadow_epic", size = "Large" }
		expect(partyOf({ large }, nil, had).isPremiere).toBe(false)
		local golden: PenEntry = { species = "meadow_epic", mutation = "Golden" }
		expect(partyOf({ golden }, nil, had).isPremiere).toBe(false)
	end)

	it("is one for each species in Crystal and in Shadow", function()
		local had = { meadow_common = { Normal = true, Crystal = true } }
		expect(partyOf({ SHADOW }, nil, had).isPremiere).toBe(true)
		local crystal: PenEntry = { species = "meadow_common", mutation = "Crystal" }
		expect(partyOf({ crystal }, nil, had).isPremiere).toBe(false)
		expect(partyOf({ { species = "meadow_rare", mutation = "Crystal" } }, nil, had).isPremiere).toBe(
			true
		)
	end)

	it("tells the one of a cart that is a premiere before one that makes more", function()
		local had = { meadow_epic = { Normal = true } }
		local party = partyOf({ EPIC, SHADOW }, nil, had)
		expect(party.best).toEqual(SHADOW)
		expect(party.isPremiere).toBe(true)
	end)
end)

describe("PartyRules.of the very first beast", function()
	it("is the first only for who never brought any home", function()
		expect(partyOf({ COMMON }).isFirst).toBe(true)
		local had: Collection.Obtained = { meadow_uncommon = { Normal = true } }
		expect(partyOf({ COMMON }, nil, had).isFirst).toBe(false)
	end)

	it("is not the first while nobody knows what the player had", function()
		local party = assert(PartyRules.of({ COMMON }, { COMMON }, 1, nil), "expected a party")
		expect(party.isFirst).toBe(false)
	end)
end)
