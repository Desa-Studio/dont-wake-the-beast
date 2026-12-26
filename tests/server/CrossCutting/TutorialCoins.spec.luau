--!strict
-- Tests for Tutorial, the coins of a new species (spec 013): while the collection is out of sight they are paid as
-- the beast gets home; after that they wait in it, as always.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Tutorial)
local CollectionRules = require(ReplicatedStorage.Shared.Rules.CollectionRules)
local TutorialRules = require(ReplicatedStorage.Shared.Rules.TutorialRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local TutorialSteps = require(ReplicatedStorage.Tests.server.CrossCutting.TutorialSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local USER_ID = 7601

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- What waits in the collection of the player of `session`.
local function due(session: Context.Session): unknown
	return assert(session.profile, "expected a profile").collectionDue
end

describe("The coins of a new species in the tutorial", function()
	it("are paid as the beast gets home, once", function()
		local player, session = TutorialSteps.enter(h, USER_ID, 0)
		TutorialSteps.capturePointed(h, player, session)
		TutorialSteps.deliver(h, session)

		local coins = CollectionRules.findCoins(Config.FirstSpecies, "Normal")
		expect(h.ctx.Wallet.balanceOf(session)).toBe(coins)
		expect(due(session)).toEqual({})
		local again =
			ServerHarness.act(h, session, "ClaimSpeciesReward", { species = Config.FirstSpecies })
		expect(again).toEqual({ ok = false, code = "already_claimed" })

		PenSteps.carryHome(h, player, session)
		expect(h.ctx.Wallet.balanceOf(session)).toBe(coins)
	end)

	it("are paid for the golden one too, and wait in the collection from then on", function()
		local player, session = TutorialSteps.enter(h, USER_ID, TutorialRules.STEPS - 1, {
			beasts = PenSteps.beasts(1, Config.RareSpecies),
			collection = { [Config.RareSpecies] = { Normal = true } },
			coins = 100,
		})
		TutorialSteps.upgrade(h, session)
		TutorialSteps.capturePointed(h, player, session)
		TutorialSteps.deliver(h, session)
		local coins = CollectionRules.findCoins(Config.RareSpecies, "Golden")
		expect(h.ctx.Wallet.balanceOf(session)).toBe(coins)
		expect(due(session)).toEqual({})

		PenSteps.carryHome(h, player, session)
		expect(h.ctx.Wallet.balanceOf(session)).toBe(coins)
		expect(due(session)).toEqual({ meadow_common = { Normal = true } })
	end)
end)
