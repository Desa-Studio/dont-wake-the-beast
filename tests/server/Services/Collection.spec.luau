--!strict
-- Tests for Collection: what the server notes of each delivery (decision D95) and what a player who
-- comes back finds noted. The rewards are in CollectionRewards.spec.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local Collection = require(ReplicatedStorage.Shared.Types.Collection)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local HarnessModules = require(ReplicatedStorage.Tests.server.HarnessModules)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CollectionSteps = require(ReplicatedStorage.Tests.server.Services.CollectionSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local A = 8000000001
-- Longer than a Common sleeps in the arms, the escape window included.
local UNTIL_AWAKE = 120

local h: ServerHarness.Harness

local collectionOf = CollectionSteps.collectionOf
local viewOf = CollectionSteps.viewOf

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Collection notes", function()
	it("notes a delivered beast and its mutation", function()
		local player, session = PenSteps.seeded(h, A, {})
		expect(viewOf(h, player)).toEqual({ obtained = {}, claimed = {} })

		CollectionSteps.deliver(h, session, "meadow_common")
		CollectionSteps.deliver(h, session, "meadow_common", "Golden")

		local expected = { meadow_common = { Normal = true, Golden = true } }
		expect(collectionOf(session)).toEqual(expected)
		expect(viewOf(h, player)).toEqual({ obtained = expected, claimed = {} })
		expect(h.ctx.Collection.has(session, "meadow_common")).toBe(true)
		expect(h.ctx.Collection.has(session, "meadow_rare")).toBe(false)
	end)

	it("notes a beast sold at the door", function()
		local beasts = PenSteps.beasts(10, "meadow_common")
		local _, session = PenSteps.seeded(h, A, { beasts = beasts })
		CollectionSteps.deliver(h, session, "meadow_uncommon")
		-- It waits in the arms: nothing was delivered yet.
		expect(collectionOf(session)).toEqual({ meadow_common = { Normal = true } })

		local sale = { index = 0, species = "meadow_uncommon" }
		assert(ServerHarness.act(h, session, "ResolveFullPen", sale).ok, "expected a sale")

		expect(collectionOf(session)).toEqual({
			meadow_common = { Normal = true },
			meadow_uncommon = { Normal = true },
		})
	end)

	it("does not note one that got away", function()
		local _, session = PenSteps.seeded(h, A, {})
		local escaped = 0
		h.ctx.Trip.BeastEscaped:Connect(function()
			escaped += 1
		end)
		PenSteps.away(h, session)
		CollectionSteps.capture(h, session, "meadow_common")

		ServerHarness.run(h, UNTIL_AWAKE)

		expect(escaped).toBe(1)
		expect(collectionOf(session)).toEqual({})
	end)
end)

describe("Collection saves", function()
	it("asks for a save only for something new", function()
		local _, session = PenSteps.seeded(h, A, {})
		local saveSoon = jest.spyOn(h.ctx.Persistence, "saveSoon")

		-- One for the pen, which Trip asks for, and one for the note.
		CollectionSteps.deliver(h, session, "meadow_common")
		expect(saveSoon).toHaveBeenCalledTimes(2)

		CollectionSteps.deliver(h, session, "meadow_common")
		expect(saveSoon).toHaveBeenCalledTimes(3)
	end)

	it("counts a note whose save was refused", function()
		local Log = require(ReplicatedStorage.Shared.Infra.Log)
		local _, session = PenSteps.seeded(h, A, {})
		jest.spyOn(h.ctx.Persistence, "saveSoon").mockReturnValue(false)

		CollectionSteps.deliver(h, session, "meadow_common")
		-- Nothing new: it asks for no save.
		CollectionSteps.deliver(h, session, "meadow_common")

		expect(Log.counter("Collection", "save_failed")).toBe(1)
	end)

	it("tells its peers of each new species and form once", function()
		local _, session = PenSteps.seeded(h, A, {})
		local noted: { string } = {}
		h.ctx.Collection.Noted:Connect(
			function(who: Session, species: string, form: Collection.Form)
				expect(who).toBe(session)
				table.insert(noted, `{species} {form}`)
			end
		)

		CollectionSteps.deliver(h, session, "meadow_common")
		CollectionSteps.deliver(h, session, "meadow_common")
		CollectionSteps.deliver(h, session, "meadow_common", "Shadow")

		expect(noted).toEqual({ "meadow_common Normal", "meadow_common Shadow" })
	end)
end)

describe("Collection of a returning player", function()
	it("notes what is already in the pen when its note was lost", function()
		local saveSoon = jest.spyOn(h.ctx.Persistence, "saveSoon")
		local beasts: { PenSteps.Saved } = {}
		for _, species in CollectionSteps.MEADOW do
			local entry: PenSteps.Saved = { species = species }
			table.insert(beasts, entry)
		end
		local player, session = PenSteps.seeded(h, A, { beasts = beasts, collection = {} })

		expect(collectionOf(session)).toEqual(CollectionSteps.meadow())
		expect(viewOf(h, player)).toEqual({ obtained = CollectionSteps.meadow(), claimed = {} })
		-- The pen gives it back on every entry, and a save now would hold back the player's next one.
		expect(saveSoon).never.toHaveBeenCalled()
	end)

	it("keeps that note when the beast is sold right away and the server dies", function()
		local beasts = PenSteps.beasts(1, "meadow_rare")
		local _, session = PenSteps.seeded(h, A, { beasts = beasts, collection = {} })

		local sale = { index = 1, species = "meadow_rare" }
		assert(ServerHarness.act(h, session, "SellBeast", sale).ok, "expected a sale")

		-- What the store has with no last save.
		local saved = PenSteps.saved(h, A)
		expect(saved.beasts).toEqual({})
		expect(saved.collection).toEqual({ meadow_rare = { Normal = true } })
	end)

	it("keeps what it had noted, unknown species included, and saves nothing", function()
		local saveSoon = jest.spyOn(h.ctx.Persistence, "saveSoon")
		local noted = { meadow_common = { Crystal = true }, meadow_dragon = { Normal = true } }

		local player, session = PenSteps.seeded(h, A, { collection = noted })

		expect(collectionOf(session)).toEqual(noted)
		expect(viewOf(h, player)).toEqual({ obtained = noted, claimed = {} })
		expect(saveSoon).never.toHaveBeenCalled()
	end)
end)

describe("Collection.isComplete", function()
	it("is complete with every species that is not Legendary", function()
		local noted: Collection.Obtained = {}
		for _, biome in { "meadow", "swamp", "canyon", "frost", "volcano" } do
			for _, rarity in { "common", "uncommon", "rare", "epic" } do
				noted[`{biome}_{rarity}`] = { Normal = true }
			end
		end
		local _, session = PenSteps.seeded(h, A, { collection = noted })
		expect(h.ctx.Collection.isComplete(session)).toBe(true)

		local _, other = PenSteps.seeded(h, A + 1, { collection = CollectionSteps.meadow() })
		expect(h.ctx.Collection.isComplete(other)).toBe(false)
	end)
end)

describe("The game without Collection", function()
	it("lets the game run without its module", function()
		ServerHarness.destroy(h)
		jest.resetModules()
		local modules: { string | Lifecycle.Module } = {}
		for _, name in HarnessModules.BOOT_ORDER do
			if name ~= "Collection" then
				table.insert(modules, name)
			end
		end
		h = ServerHarness.boot({ modules = modules })
		local player, session = PenSteps.seeded(h, A, {})

		CollectionSteps.deliver(h, session, "meadow_common")

		expect(#h.ctx.Pen.entriesOf(session)).toBe(1)
		expect(ServerHarness.lastState(h, player, "collection")).toBeNil()
	end)
end)
