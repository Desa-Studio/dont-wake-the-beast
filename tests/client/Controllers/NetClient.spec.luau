--!strict
-- Tests for NetClient: an intent goes out with a fresh opId and comes back as a result.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local Schema = require(ReplicatedStorage.Shared.Infra.Net.Schema)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Context = require(ReplicatedStorage.Shared.Types.Context)

local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Sent = { name: string, args: Context.ActionArgs, opId: string }

local SERVER_ERROR = { ok = false, code = "server_error" }

local NetClient: ClientContext.NetClientController
local Log: typeof(require(ReplicatedStorage.Shared.Infra.Log))
local sent: { Sent }
-- What the fake server does with a call: its return travels back, and it may throw.
local respond: () -> unknown

local function respondWith(answer: unknown)
	respond = function()
		return answer
	end
end

local function boot()
	local deps: ClientContext.ClientDeps = {
		net = {
			invokeAction = function(name: string, args: Context.ActionArgs, opId: string): unknown
				table.insert(sent, { name = name, args = args, opId = opId })
				return respond()
			end,
			onState = function()
				return function() end
			end,
			onNotice = function()
				return function() end
			end,
		},
	}
	Lifecycle.run({ NetClient }, deps)
end

beforeEach(function()
	-- The controller keeps its state in the module, so every test loads a fresh copy.
	jest.resetModules()
	Log = require(ReplicatedStorage.Shared.Infra.Log)
	NetClient = require(StarterPlayer.StarterPlayerScripts.Client.Controllers.NetClient)
	sent = {}
	respondWith({ ok = true, value = 3 })
	boot()
end)

describe("NetClient.request on the way out", function()
	it("sends the action with its arguments and a well-formed opId", function()
		NetClient.request("Feed", { amount = 2 })

		expect(#sent).toBe(1)
		expect(sent[1].name).toBe("Feed")
		expect(sent[1].args).toEqual({ amount = 2 })
		expect(Schema.opId(sent[1].opId)).toBe(true)
	end)

	it("sends an empty table when the action takes no arguments", function()
		NetClient.request("Ping")

		expect(sent[1].args).toEqual({})
	end)

	it("gives every request its own opId", function()
		NetClient.request("Ping")
		NetClient.request("Ping")

		expect(sent[1].opId).never.toBe(sent[2].opId)
	end)
end)

describe("NetClient.request on the way back", function()
	it("returns what the server answered", function()
		expect(NetClient.request("Ping")).toEqual({ ok = true, value = 3 })

		respondWith({ ok = false, code = "rate_limited" })
		expect(NetClient.request("Ping")).toEqual({ ok = false, code = "rate_limited" })
	end)

	it("returns server_error and logs when the call fails", function()
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)
		respond = function(): unknown
			error("the server went away")
		end

		expect(NetClient.request("Ping")).toEqual(SERVER_ERROR)
		expect(warn).toHaveBeenCalledTimes(1)
	end)

	it("returns server_error when the answer is not a result", function()
		jest.spyOn(Log, "warn").mockImplementation(function() end)

		respondWith(nil)
		expect(NetClient.request("Ping")).toEqual(SERVER_ERROR)
		respondWith("ok")
		expect(NetClient.request("Ping")).toEqual(SERVER_ERROR)
		respondWith({ ok = false })
		expect(NetClient.request("Ping")).toEqual(SERVER_ERROR)
	end)
end)
