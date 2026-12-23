--!strict
-- Tests for Persistence.saveSoon (decision D75): one save per SaveGapSeconds per session, the
-- rest left pending, one at most, for the loop to make when the gap ends.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Rewards = require(ReplicatedStorage.Shared.Config.Collection).Rewards
local CollectionRules = require(ReplicatedStorage.Shared.Rules.CollectionRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local A, B = 8000000001, 8000000002
local SPAWN = Vector3.new(0, 3, 0)
local COMMON = "meadow_common"
local UNCOMMON = "meadow_uncommon"

local h: ServerHarness.Harness

-- How many times the profile session the store holds now for `userId` saved.
local function saves(userId: number): number
	return assert(h.store:active(PenSteps.keyOf(userId)), "expected an open profile").saves
end

local function saveSoon(session: Session): boolean
	return h.ctx.Persistence.saveSoon(session)
end

local function profileOf(session: Session): { [string]: any }
	-- Reason: the test writes a field straight into the profile to see which save carried it.
	return assert(session.profile, "expected the profile") :: any
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Persistence.saveSoon", function()
	it("saves at once when the last save was 6 s ago or more", function()
		local _, session = ServerHarness.enter(h, A, SPAWN)

		expect(saveSoon(session)).toBe(true)
		expect(saves(A)).toBe(1)
		h.clock:advance(6)
		expect(saveSoon(session)).toBe(true)

		expect(saves(A)).toBe(2)
		ServerHarness.step(h, 10)
		expect(saves(A)).toBe(2)
	end)

	it("leaves one save pending inside 6 s and makes it when the gap ends", function()
		local _, session = ServerHarness.enter(h, A, SPAWN)

		saveSoon(session)
		ServerHarness.step(h, 1)
		profileOf(session).coins = 77
		expect(saveSoon(session)).toBe(true)
		ServerHarness.step(h, 4)
		expect(saves(A)).toBe(1)
		ServerHarness.step(h, 1)

		expect(saves(A)).toBe(2)
		expect(PenSteps.saved(h, A).coins).toBe(77)
		ServerHarness.step(h, 10)
		expect(saves(A)).toBe(2)
	end)
end)

describe("Persistence.saveNow beside saveSoon", function()
	it("saveNow always saves and counts as the last save", function()
		local _, session = ServerHarness.enter(h, A, SPAWN)

		saveSoon(session)
		ServerHarness.step(h, 1)
		expect(h.ctx.Persistence.saveNow(session)).toBe(true)
		expect(saves(A)).toBe(2)
		ServerHarness.step(h, 1)
		saveSoon(session)
		ServerHarness.step(h, 4)
		expect(saves(A)).toBe(2)
		ServerHarness.step(h, 1)

		expect(saves(A)).toBe(3)
	end)

	it("a saveNow takes along the save left pending", function()
		local _, session = ServerHarness.enter(h, A, SPAWN)

		saveSoon(session)
		ServerHarness.step(h, 1)
		saveSoon(session)
		h.ctx.Persistence.saveNow(session)
		ServerHarness.step(h, 10)

		expect(saves(A)).toBe(2)
	end)
end)

describe("Persistence.saveSoon when the session ends", function()
	it("forgets a pending save of a player who leaves", function()
		local player, session = ServerHarness.enter(h, A, SPAWN)
		local first = assert(h.store:active(PenSteps.keyOf(A)), "expected an open profile")

		saveSoon(session)
		ServerHarness.step(h, 1)
		profileOf(session).coins = 77
		saveSoon(session)
		h.players:leave(player)
		ServerHarness.step(h, 10)

		-- The store saved it on the way out; nothing more was asked of the closed profile.
		expect(first.saves).toBe(1)
		expect(PenSteps.saved(h, A).coins).toBe(77)
		-- Back on the same server inside the gap: the new session saves at once.
		local _, again = ServerHarness.enter(h, A, SPAWN)
		expect(saveSoon(again)).toBe(true)
		expect(saves(A)).toBe(1)
	end)

	it("forgets a pending save, and takes none, once the store ended the session", function()
		local _, session = ServerHarness.enter(h, A, SPAWN)

		saveSoon(session)
		ServerHarness.step(h, 1)
		saveSoon(session)
		-- What Persistence does when the store ends the profile session (decision D68).
		h.ctx.PlayerSession.markEnded(session)
		ServerHarness.step(h, 10)

		expect(saves(A)).toBe(1)
		expect(saveSoon(session)).toBe(false)
	end)
end)

describe("Persistence.saveSoon edges", function()
	it("saves the others when one save throws", function()
		local Log = require(ReplicatedStorage.Shared.Infra.Log)
		local _, first = ServerHarness.enter(h, A, SPAWN)
		local _, second = ServerHarness.enter(h, B, SPAWN)
		saveSoon(first)
		saveSoon(second)
		ServerHarness.step(h, 1)
		saveSoon(first)
		saveSoon(second)
		-- Whichever pending save the loop makes first throws; the other one goes through.
		local thrown = false
		for _, userId in { A, B } do
			local stored = assert(h.store:active(PenSteps.keyOf(userId)), "expected a profile")
			local save = stored.Save
			stored.Save = function(self)
				if not thrown then
					thrown = true
					error("the store failed")
				end
				save(self)
			end
		end
		local failed = Log.counter("Persistence", "save_failed")
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)

		ServerHarness.step(h, 5)

		expect(thrown).toBe(true)
		expect(saves(A) + saves(B)).toBe(3)
		expect(Log.counter("Persistence", "save_failed")).toBe(failed + 1)
		expect(warn).toHaveBeenCalledWith(
			"Persistence",
			expect.stringContaining("the store failed")
		)
	end)
end)

describe("Persistence.saveSoon after a save that throws", function()
	it("makes the save again when another gap ends", function()
		local Log = require(ReplicatedStorage.Shared.Infra.Log)
		jest.spyOn(Log, "warn").mockImplementation(function() end)
		local _, session = ServerHarness.enter(h, A, SPAWN)
		saveSoon(session)
		ServerHarness.step(h, 1)
		profileOf(session).coins = 77
		saveSoon(session)
		local stored = assert(h.store:active(PenSteps.keyOf(A)), "expected a profile")
		local save, tries = stored.Save, 0
		stored.Save = function(self)
			tries += 1
			if tries == 1 then
				error("the store failed")
			end
			save(self)
		end
		ServerHarness.step(h, 5)
		expect(PenSteps.saved(h, A).coins).toBe(0)

		-- Not on every frame: a store that fails is not asked sooner than one that works.
		ServerHarness.step(h, 5)
		expect(tries).toBe(1)
		ServerHarness.step(h, 1)

		-- The server may die before the last save: what the player earned is in the store.
		expect(PenSteps.saved(h, A).coins).toBe(77)
		ServerHarness.step(h, 10)
		expect(tries).toBe(2)
	end)
end)

-- Has the first save of the profile of A throw, and returns how many were tried.
local function failOnce(): () -> number
	local stored = assert(h.store:active(PenSteps.keyOf(A)), "expected a profile")
	local save, tries = stored.Save, 0
	stored.Save = function(self)
		tries += 1
		if tries == 1 then
			error("the store failed")
		end
		save(self)
	end
	return function(): number
		return tries
	end
end

-- How many saves failed so far.
local function count(): number
	return require(ReplicatedStorage.Shared.Infra.Log).counter("Persistence", "save_failed")
end

describe("Persistence when a save asked for by an action throws", function()
	beforeEach(function()
		jest.spyOn(require(ReplicatedStorage.Shared.Infra.Log), "warn")
			.mockImplementation(function() end)
	end)

	it("answers a collection reward as paid and saves it when the gap ends", function()
		local _, session = ServerHarness.enter(h, A, SPAWN)
		local profile = profileOf(session)
		local obtained = {}
		for _, species in CollectionRules.speciesOf("Meadow") do
			obtained[species.id] = { Normal = true }
		end
		profile.collection = obtained
		local tries, failed = failOnce(), count()

		local result = ServerHarness.act(h, session, "ClaimCollectionReward", { biome = "Meadow" })

		expect(result.ok).toBe(true)
		expect(profile.coins).toBe(Rewards.Meadow)
		expect(count()).toBe(failed + 1)
		ServerHarness.step(h, 5)
		expect(tries()).toBe(1)
		ServerHarness.step(h, 1)
		expect(tries()).toBe(2)
		expect(PenSteps.saved(h, A).coins).toBe(Rewards.Meadow)
	end)

	it("saveNow leaves the save pending instead of failing whoever asked for it", function()
		local _, session = ServerHarness.enter(h, A, SPAWN)
		profileOf(session).coins = 77
		local tries, failed = failOnce(), count()

		local ok, saved = pcall(h.ctx.Persistence.saveNow, session)

		expect({ ok, saved } :: { unknown }).toEqual({ true, true })
		expect(count()).toBe(failed + 1)
		ServerHarness.step(h, 6)
		expect(tries()).toBe(2)
		expect(PenSteps.saved(h, A).coins).toBe(77)
	end)
end)

describe("Persistence.saveSoon edges of a closed session", function()
	it("forgets the last save of a session that closed", function()
		local SaveGap = require(ServerScriptService.Server.Services.Persistence.SaveGap)
		local player, session = ServerHarness.enter(h, A, SPAWN)
		expect(saveSoon(session)).toBe(true)
		-- No cleanup stops another (SessionCleanup.spec); here the whole trove fails, Persistence's
		-- release included. SaveGap is the copy Persistence loaded: the spec reset the modules before
		-- booting.
		-- Reason: shadows the method of this one trove, which the session typed as Packages.Trove.
		local trove: any = session.trove
		trove.Destroy = function()
			error("a cleanup failed")
		end

		h.players:leave(player)

		expect(SaveGap.open(session, h.clock:now())).toBe(true)
	end)
end)

describe("Persistence.saveSoon from the game", function()
	it("ResolveFullPen that sells one beast and lets the other in saves once at once", function()
		local beasts = PenSteps.beasts(9, COMMON)
		local uncommon: PenSteps.Saved = { species = UNCOMMON }
		table.insert(beasts, 3, uncommon)
		local player, session = PenSteps.seeded(h, A, { beasts = beasts })
		PenSteps.carryHome(h, player, session)
		local before = saves(A)

		local result =
			ServerHarness.act(h, session, "ResolveFullPen", { index = 3, species = UNCOMMON })

		expect(result.ok).toBe(true)
		expect(saves(A)).toBe(before + 1)
		ServerHarness.step(h, 6)
		expect(saves(A)).toBe(before + 2)
	end)
end)
