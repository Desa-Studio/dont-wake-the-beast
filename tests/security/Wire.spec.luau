--!strict
-- Tests for the remotes that only go from the server to the client (E09): a modified client can fire them
-- the other way. What nobody hears, Roblox keeps in the memory of the server; here it is heard, counted
-- and let go.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Signal = require(ReplicatedStorage.Packages.Signal)

local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- A remote as the server sees it: `OnServerEvent` is what a client fires.
-- Reason: a test has no client that fires a real one.
type Remote = { [string]: any }

-- The remotes a server made, by their name.
local made: { [string]: Remote }
-- Reason: required after `jest.resetModules`, so they are the copies of this test.
local Net: any
local Log: any

local function make(_className: string, name: string): Remote
	local remote: Remote = {
		OnServerEvent = Signal.new(),
		FireClient = function() end,
	}
	made[name] = remote
	return remote
end

beforeEach(function()
	jest.resetModules()
	Net = require(ReplicatedStorage.Shared.Infra.Net)
	Log = require(ReplicatedStorage.Shared.Infra.Log)
	made = {}
end)

describe("A remote that only goes to the client", function()
	it("is heard and let go when a client fires it at the server", function()
		Net.over(make)

		for _, name in { "State", "Notice" } do
			made[name].OnServerEvent:Fire({}, string.rep("a", 100))
		end

		expect(Log.counter("Net", "wrong_way")).toBe(2)
	end)
end)
