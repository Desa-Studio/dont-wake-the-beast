--!strict
-- Tests for what the server keeps of a refusal (E09): how many there were of each reason, and nothing
-- that says who asked.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local RefusalCodes = require(ReplicatedStorage.Shared.Infra.Net.RefusalCodes)
local Attacks = require(ReplicatedStorage.Tests.security.Attacks)
local Scene = require(ReplicatedStorage.Tests.security.Scene)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local SCOPE = "NetRouter"

local h: ServerHarness.Harness?
-- Reason: required after `jest.resetModules`, so it is the copy the services write on.
local Log: any

-- One attack for each different code.
local function onePerCode(): { Attacks.Attack }
	local chosen, seen = {}, {} :: { [string]: true }
	for _, attack in Attacks.all do
		if not seen[attack.code] then
			seen[attack.code] = true
			table.insert(chosen, attack)
		end
	end
	return chosen
end

-- Takes the server of the last attack away.
local function clear()
	if h then
		ServerHarness.destroy(h)
		h = nil
	end
end

-- Boots a server and leaves `attack` ready; returns what sends it.
local function arranged(attack: Attacks.Attack): () -> ()
	clear()
	jest.resetModules()
	Log = require(ReplicatedStorage.Shared.Infra.Log)
	local server = ServerHarness.boot()
	h = server
	local scene = Scene.enter(server, attack)
	local args = attack.arrange(scene)
	return function()
		ServerHarness.act(server, scene.session, attack.action, args)
	end
end

-- How many refusals of each code the router counted.
local function counts(): { [string]: number }
	local all: { [string]: number } = {}
	for _, codes in RefusalCodes.byAction do
		for _, code in codes do
			all[code] = Log.counter(SCOPE, code)
		end
	end
	for _, code in RefusalCodes.common do
		all[code] = Log.counter(SCOPE, code)
	end
	return all
end

-- Notes in `into` every text the server logs or counts from now on.
local function record(into: { string })
	for _, name in { "info", "warn", "count" } do
		jest.spyOn(Log, name).mockImplementation(function(scope: string, text: string)
			table.insert(into, `{scope} {text}`)
		end)
	end
end

afterEach(function()
	jest.restoreAllMocks()
	clear()
end)

describe("A refusal", function()
	it("counts each refusal by its reason", function()
		for _, attack in onePerCode() do
			local send = arranged(attack)
			local expected = counts()
			expected[attack.code] += 1

			send()

			expect({ attack.name, counts() }).toEqual({ attack.name, expected })
		end
	end)

	it("writes no name and no id of a player", function()
		for _, attack in onePerCode() do
			local send = arranged(attack)
			local written: { string } = {}
			record(written)

			send()

			expect({ attack.name, #written > 0 }).toEqual({ attack.name, true })
			for _, text in written do
				for _, userId in { Scene.ATTACKER, Scene.NEIGHBOUR } do
					-- The name of a player of the harness holds the id.
					expect(string.find(text, `{userId}`, 1, true)).toBeNil()
				end
			end
		end
	end)
end)
