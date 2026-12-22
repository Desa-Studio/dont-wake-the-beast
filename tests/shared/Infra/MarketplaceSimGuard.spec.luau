--!strict
-- Tests for where MarketplaceSim may exist. It gives paid things for free, so a published server of
-- any universe but the test one must not be able to build it, however Main is wired.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local DevToolsConfig = require(ReplicatedStorage.Shared.Config.DevTools)
local FakeMarketplace = require(ReplicatedStorage.Tests.fakes.FakeMarketplace)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- The server the simulator is told it runs in, and what it asked the rule about.
local server = { gameId = 0, isStudio = true }
local asked: { unknown } = {}

-- The real rule, answering about `server` instead of about the Studio that runs the tests. The
-- simulator is required after this, or it would hold the rule itself.
jest.mock(ReplicatedStorage.Shared.Rules.DevToolsRules, function()
	local real = jest.requireActual(ReplicatedStorage.Shared.Rules.DevToolsRules)
	return {
		isEnabled = function(gameId: number, isStudio: boolean): boolean
			asked = { gameId, isStudio }
			return real.isEnabled(server.gameId, server.isStudio)
		end,
	}
end)

local MarketplaceSim = require(ReplicatedStorage.Shared.Infra.MarketplaceSim)

-- Builds a simulator in a server of the universe `gameId`.
local function build(gameId: number, isStudio: boolean): MarketplaceSim.Sim
	server.gameId, server.isStudio = gameId, isStudio
	return MarketplaceSim.new(FakeMarketplace.new():asMarketplace(), function() end)
end

describe("Where MarketplaceSim may exist", function()
	it("cannot be built in a published server of any other universe", function()
		for _, gameId in
			{ 0, 1, DevToolsConfig.TestUniverseId - 1, DevToolsConfig.TestUniverseId + 1 }
		do
			expect(function()
				build(gameId, false)
			end).toThrow("no trial purchases")
		end
	end)

	it("can be built in a published server of the test universe", function()
		expect(build(DevToolsConfig.TestUniverseId, false).mode()).toBe("Buy")
	end)

	it("can be built in Studio, whatever the universe", function()
		expect(build(0, true).mode()).toBe("Buy")
		expect(build(DevToolsConfig.TestUniverseId + 1, true).mode()).toBe("Buy")
	end)

	it("asks the rule about the server it really runs in", function()
		build(0, true)
		expect(asked).toEqual({ game.GameId, RunService:IsStudio() } :: { unknown })
	end)
end)
