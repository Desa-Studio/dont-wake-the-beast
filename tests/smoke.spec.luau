--!strict
-- Smoke test: proves the runner reaches the game's shared code.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Game = require(ReplicatedStorage.Shared.Config.Game)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("Config.Game", function()
	it("Config.Game is frozen and titled Don't Wake the Beast!", function()
		expect(table.isfrozen(Game)).toBe(true)
		expect(Game.Title).toBe("Don't Wake the Beast!")
	end)
end)
