--!strict
-- Tests for Persistence when the store could not write a profile: ProfileStore throws nothing, it only
-- says so in OnError, and by itself it would not try again until its autosave (up to 300 s).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Rewards = require(ReplicatedStorage.Shared.Config.Collection).Rewards
local CollectionRules = require(ReplicatedStorage.Shared.Rules.CollectionRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)
local ShopSteps = require(ReplicatedStorage.Tests.server.Services.Shop.ShopSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local A = 8000000011
local KEY = PenSteps.keyOf(A)
local STORE = "PlayerProfiles"
local SPAWN = Vector3.new(0, 3, 0)

local h: ServerHarness.Harness

local function profileOf(session: Session): { [string]: any }
	-- Reason: the test writes a field straight into the profile to see which save carried it.
	return assert(session.profile, "expected the profile") :: any
end

-- How many saves of A the store wrote.
local function saves(): number
	return assert(h.store:active(KEY), "expected an open profile").saves
end

-- How many saves Persistence counted as failed.
local function failures(): number
	return require(ReplicatedStorage.Shared.Infra.Log).counter("Persistence", "save_failed")
end

-- The player of A, with 77 coins that no save carried yet.
local function enter(): Session
	local _, session = ServerHarness.enter(h, A, SPAWN)
	profileOf(session).coins = 77
	return session
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	h = ServerHarness.boot()
	jest.spyOn(require(ReplicatedStorage.Shared.Infra.Log), "warn")
		.mockImplementation(function() end)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Persistence when the store could not write", function()
	it("saves again 6 s later, once", function()
		local session = enter()
		h.store:failSaves(1)

		expect(h.ctx.Persistence.saveNow(session)).toBe(true)
		ServerHarness.step(h, 5)
		expect(saves()).toBe(0)
		ServerHarness.step(h, 1)

		-- The server may die before the last save: what the player earned is in the store.
		expect(PenSteps.saved(h, A).coins).toBe(77)
		ServerHarness.run(h, 20)
		expect(saves()).toBe(1)
	end)

	it("counts 6 s from when the store said so", function()
		local session = enter()
		h.store:holdSaves()
		h.ctx.Persistence.saveSoon(session)
		ServerHarness.step(h, 4)
		h.store:failHeldSave()
		h.store:finishSaves()

		ServerHarness.step(h, 5)
		expect(saves()).toBe(0)
		ServerHarness.step(h, 1)

		expect(PenSteps.saved(h, A).coins).toBe(77)
	end)
end)

describe("Persistence when the save of an action could not be written", function()
	it("answers a collection reward as paid and saves it later", function()
		local _, session = ServerHarness.enter(h, A, SPAWN)
		local profile = profileOf(session)
		local obtained = {}
		for _, species in CollectionRules.speciesOf("Meadow") do
			obtained[species.id] = { Normal = true }
		end
		profile.collection = obtained
		h.store:failSaves(1)

		local result = ServerHarness.act(h, session, "ClaimCollectionReward", { biome = "Meadow" })

		expect(result.ok).toBe(true)
		expect(PenSteps.saved(h, A).coins).toBe(0)
		ServerHarness.step(h, 6)
		expect(PenSteps.saved(h, A).coins).toBe(Rewards.Meadow)
	end)

	it("counts each failure once", function()
		local session = enter()
		local before = failures()
		h.store:failSaves(2)

		h.ctx.Persistence.saveNow(session)
		expect(failures()).toBe(before + 1)
		ServerHarness.step(h, 6)
		expect(failures()).toBe(before + 2)
		ServerHarness.step(h, 6)

		expect(failures()).toBe(before + 2)
		expect(saves()).toBe(1)
	end)
end)

describe("Persistence in a long outage", function()
	it("keeps one save on its way, however long the store takes to fail", function()
		local session = enter()
		h.store:holdSaves()
		h.ctx.Persistence.saveNow(session)

		-- Each one takes 30 s to fail, as the DataStore does while it retries on its own.
		for _ = 1, 5 do
			ServerHarness.run(h, 30)
			expect(h.store:heldSaves()).toBe(1)
			h.store:failHeldSave()
			expect(h.store:heldSaves()).toBe(0)
		end
		ServerHarness.run(h, 7)
		h.store:finishSaves()

		expect(PenSteps.saved(h, A).coins).toBe(77)
		ServerHarness.run(h, 20)
		expect(saves()).toBe(1)
	end)

	it("tries once each 6 s when the store fails at once", function()
		local session = enter()
		local before = failures()
		h.store:failSaves(100)

		h.ctx.Persistence.saveNow(session)
		for _ = 1, 10 do
			ServerHarness.step(h, 6)
			ServerHarness.step(h, 0)
		end

		expect(failures()).toBe(before + 11)
	end)
end)

describe("Persistence and the errors that are not of a save of its own", function()
	local function expectNothing(storeName: string, key: string)
		local before = failures()
		h.storeEvents.OnError:Fire("throttled", storeName, key)
		ServerHarness.run(h, 20)
		expect(failures()).toBe(before)
	end

	it("does nothing for another store or another key", function()
		enter()

		expectNothing("Leaderboard", KEY)
		expectNothing(STORE, PenSteps.keyOf(A + 1))
		expect(saves()).toBe(0)
	end)

	it("does nothing for a profile that is still loading", function()
		h.players:join(A)
		expectNothing(STORE, KEY)

		h.store:answer()
		ServerHarness.run(h, 20)
		expect(saves()).toBe(0)
	end)

	it("does nothing for a player who left: the store repeats the last save itself", function()
		local player = ServerHarness.enter(h, A, SPAWN)
		local stored = assert(h.store:active(KEY), "expected an open profile")
		h.players:leave(player)

		expectNothing(STORE, KEY)
		expect(stored.saves).toBe(0)
	end)
end)

describe("Persistence while a receipt waits for its save", function()
	it("makes no save besides the ones of the wait", function()
		local _, session = PenSteps.seeded(h, A, {})
		local before = failures()
		h.store:failSaves(1)
		local decision = ShopSteps.receipt(h, session, "CoinsSmall", "r1")

		ServerHarness.run(h, 14)
		task.wait()
		expect({ failed = failures() - before, saved = saves() }).toEqual({ failed = 1, saved = 0 })
		expect(decision.done).toBe(false)
		ServerHarness.run(h, 1.2)
		ShopSteps.pass(h, 0)

		expect(decision.granted).toBe(true)
		expect(PenSteps.saved(h, A).purchaseIds).toEqual({ "r1" })
		ServerHarness.run(h, 20)
		expect(saves()).toBe(1)
	end)

	it("does not confirm what was not saved, and saves it once the wait is over", function()
		local _, session = PenSteps.seeded(h, A, {})
		h.store:failSaves(3)
		local decision = ShopSteps.receipt(h, session, "CoinsSmall", "r1")
		ShopSteps.giveUpSaving(h)
		expect({ decision.done, decision.granted }).toEqual({ true, false })
		expect(PenSteps.saved(h, A).purchaseIds).toEqual({})

		ServerHarness.step(h, 6)

		expect(PenSteps.saved(h, A).purchaseIds).toEqual({ "r1" })
		-- Still not confirmed: Roblox sends it again, and only then it is.
		expect(decision.granted).toBe(false)
		expect(ShopSteps.receipt(h, session, "CoinsSmall", "r1").granted).toBe(true)
		expect(#ShopSteps.profileOf(session).purchaseIds).toBe(1)
	end)

	it("still makes the save that an action asked for meanwhile", function()
		local _, session = PenSteps.seeded(h, A, {})
		h.store:failSaves(1)
		ShopSteps.receipt(h, session, "CoinsSmall", "r1")
		ServerHarness.step(h, 1)
		h.ctx.Persistence.saveSoon(session)

		ServerHarness.step(h, 5)

		expect(saves()).toBe(1)
	end)
end)
