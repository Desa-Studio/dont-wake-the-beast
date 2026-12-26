--!strict
-- Tests for Moments.Partied (J3-T2 of spec 007): a delivery is told once, by its best beast, with what it adds
-- and whether that beast is the first of its kind.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CollectionRules = require(ReplicatedStorage.Shared.Rules.CollectionRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local COMMON, EPIC = "meadow_common", "meadow_epic"

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
-- Reason: what each party came with, read field by field.
local parties: { any }

local function send(values: { [string]: unknown })
	ShopSteps.pushRaw(harness, values)
end

local function carried(id: string, species: string): { [string]: unknown }
	return { id = id, species = species, value = 80, at = 0, rate = 1 }
end

-- A pen with `commons` Common beasts and `epics` Epic ones.
local function pen(commons: number, epics: number): { { species: string } }
	local beasts: { { species: string } } = {}
	for index = 1, commons + epics do
		table.insert(beasts, { species = if index <= commons then COMMON else EPIC })
	end
	return beasts
end

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	parties = {}
	ctx.Moments.Partied:Connect(function(party)
		table.insert(parties, party)
	end)
	send({
		pen = pen(4, 0),
		uncollected = { value = 0, at = 0, rate = 8 },
		collection = { obtained = { [COMMON] = { Normal = true } }, claimed = {} },
		trip = { carried("a", EPIC), carried("b", COMMON) },
	})
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- Everything goes into a pen that doubles what its beasts make.
local function bringHome()
	send({
		trip = {},
		pen = pen(5, 1),
		uncollected = { value = 0, at = 1, rate = 50 },
		collection = {
			obtained = { [COMMON] = { Normal = true }, [EPIC] = { Normal = true } },
			claimed = {},
		},
	})
end

describe("Moments.Partied", function()
	it("tells once what a cart is worth, by its best beast", function()
		bringHome()
		expect(#parties).toBe(1)
		expect(parties[1].best.species).toBe(EPIC)
		expect(parties[1].coins).toBeCloseTo(40)
		expect(parties[1].total).toBeCloseTo(42)
		expect(parties[1].isPremiere).toBe(true)
	end)

	it("is no premiere the second time", function()
		bringHome()
		send({ trip = { carried("c", EPIC) } })
		send({ trip = {}, pen = pen(5, 2), uncollected = { value = 0, at = 2, rate = 90 } })
		expect(#parties).toBe(2)
		expect(parties[2].isPremiere).toBe(false)
	end)
end)

describe("Moments.Partied and what a new species paid", function()
	it(
		"says what its new species paid at once, and nothing of what waits in the collection",
		function()
			send({ collectionDue = {} })
			bringHome()
			expect(parties[1].found).toBe(CollectionRules.findCoins(EPIC, "Normal"))
		end
	)

	it("says all that was paid, with what waited of the same species", function()
		send({
			collection = {
				obtained = { [COMMON] = { Normal = true }, [EPIC] = { Golden = true } },
				claimed = {},
			},
			collectionDue = { [EPIC] = { Golden = true } },
		})
		send({
			trip = {},
			pen = pen(5, 1),
			uncollected = { value = 0, at = 1, rate = 50 },
			collection = {
				obtained = {
					[COMMON] = { Normal = true },
					[EPIC] = { Normal = true, Golden = true },
				},
				claimed = {},
			},
			collectionDue = {},
		})
		local both = CollectionRules.findCoins(EPIC, "Normal")
			+ CollectionRules.findCoins(EPIC, "Golden")
		expect(parties[1].found).toBe(both)
	end)

	it("says nothing of a species whose coins wait in the collection", function()
		send({ collectionDue = { [EPIC] = { Normal = true } } })
		bringHome()
		expect(parties[1].found).toBe(0)
	end)

	it("is nothing for a beast that got away", function()
		send({ trip = {} })
		expect(parties).toEqual({})
	end)
end)
