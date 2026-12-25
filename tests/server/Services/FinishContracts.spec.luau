--!strict
-- Tests for the contracts of the sprint 7 services (R001-T087): Collection and Settings boot in
-- their place, their actions are declared and the game plays as before. What each service does is
-- tested by the tasks that fill them, and the codes of the refusals by tests/security.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Actions = require(ReplicatedStorage.Shared.Infra.Net.Actions)
local Schema = require(ReplicatedStorage.Shared.Infra.Net.Schema)
local HarnessModules = require(ReplicatedStorage.Tests.server.HarnessModules)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)
local profileV6 = require(ReplicatedStorage.Tests.fixtures.ProfileV6)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local USER_ID = 7001

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot({ modules = HarnessModules.withDevTools(), devTools = true })
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- Whether the schema of the action `name` takes `args`.
local function takes(name: string, args: { [string]: unknown }): boolean
	return (Schema.check(Actions[name].args, args, Actions[name].needsOne))
end

describe("Sprint 7 services", function()
	it("boots with every module of sprint 7", function()
		local _, session = PenSteps.seeded(h, USER_ID, profileV6())

		expect(h.ctx.Collection.name).toBe("Collection")
		expect(h.ctx.Settings.name).toBe("Settings")
		expect(h.ctx.Collection.has(session, "meadow_common")).toBe(true)
		expect(h.ctx.Collection.has(session, "canyon_epic")).toBe(false)
		expect(h.ctx.Collection.isComplete(session)).toBe(false)
	end)

	it("keeps the saved collection, rewards and settings while nobody plays with them", function()
		local player = PenSteps.seeded(h, USER_ID, profileV6())

		h.players:leave(player)

		local saved = assert(h.store:saved(PenSteps.keyOf(USER_ID)), "expected a saved profile")
		local expected = profileV6()
		expected.settings.pajamas = true
		for _, field in { "collection", "collectionClaimed", "settings", "beasts" } do
			expect(saved[field]).toEqual(expected[field])
		end
	end)
end)

describe("The actions of sprint 7", function()
	it("declares the two new actions", function()
		expect(Actions.ClaimCollectionReward.mutating).toBe(true)
		expect(Actions.ClaimCollectionReward.rate).toEqual({ 3, 3 })
		expect(takes("ClaimCollectionReward", { biome = "Meadow" })).toBe(true)

		expect(Actions.SetSettings.mutating).toBe(true)
		expect(Actions.SetSettings.rate).toEqual({ 5, 5 })
		expect(takes("SetSettings", { music = false })).toBe(true)
	end)

	it("refuses to set no setting before any handler sees it", function()
		local _, session = PenSteps.seeded(h, USER_ID, {})

		local none = ServerHarness.act(h, session, "SetSettings", {})
		local one = ServerHarness.act(h, session, "SetSettings", { sound = false })

		expect(none).toEqual({ ok = false, code = "bad_request" })
		expect(one).never.toEqual({ ok = false, code = "bad_request" })
	end)

	it("sells a beast as before without a size", function()
		local beasts = PenSteps.beasts(2, "meadow_common")
		local _, session = PenSteps.seeded(h, USER_ID, { beasts = beasts })

		local sale =
			ServerHarness.act(h, session, "SellBeast", { index = 1, species = "meadow_common" })

		assert(sale.ok, "expected the sale to go through")
		expect(h.ctx.Wallet.balanceOf(session)).toBe(sale.value)
		expect(#h.ctx.Pen.entriesOf(session)).toBe(1)
	end)
end)
