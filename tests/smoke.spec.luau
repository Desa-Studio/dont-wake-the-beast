--!strict
-- Smoke test: proves the runner reaches the game's shared code, and that the game itself is not
-- running round the specs.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Game = require(ReplicatedStorage.Shared.Config.Game)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("Config.Game", function()
	it("Config.Game is frozen and titled Carry a Sleeping Beast", function()
		expect(table.isfrozen(Game)).toBe(true)
		expect(Game.Title).toBe("Carry a Sleeping Beast")
	end)
end)

describe("The place of the suite", function()
	it("does not run the game: no Main on either side and no beast nobody made", function()
		local Client = StarterPlayer.StarterPlayerScripts.Client
		expect(ServerScriptService.Server:FindFirstChild("Main")).toBeNil()
		expect(Client:FindFirstChild("Main")).toBeNil()
		expect(#CollectionService:GetTagged("Beast")).toBe(0)
	end)
end)
