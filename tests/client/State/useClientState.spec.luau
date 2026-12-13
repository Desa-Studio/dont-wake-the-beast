--!strict
-- Tests for useClientState: how a screen follows one key of the client state.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- One call to the screen's function; `value` is absent when the key has none.
type Call = { value: unknown }

local State = StarterPlayer.StarterPlayerScripts.Client.State

local useClientState: typeof(require(State.useClientState))
-- What ClientState handed to the transport: where a message from the server comes in.
local deliver: ((payload: unknown) -> ())?
local calls: { Call }

local function boot(clientState: ClientContext.ClientState)
	local deps: ClientContext.ClientDeps = {
		net = {
			invokeAction = function(): unknown
				return nil
			end,
			onState = function(listener: (payload: unknown) -> ())
				deliver = listener
				return function() end
			end,
			onNotice = function()
				return function() end
			end,
		},
	}
	Lifecycle.run({ clientState }, deps)
end

-- Delivers a message of changed values, as the server would send it.
local function receive(values: { [string]: unknown })
	assert(deliver, "expected ClientState to listen on the transport")
	deliver({ values = values, cleared = {} })
end

-- What a screen passes: it updates its pieces with the value.
local function onChange(value: unknown)
	table.insert(calls, { value = value })
end

beforeEach(function()
	-- ClientState keeps its state in the module; the helper under test must read this fresh copy.
	jest.resetModules()
	deliver = nil
	calls = {}
	boot(require(State.ClientState))
	useClientState = require(State.useClientState)
end)

describe("useClientState", function()
	it("calls back at once with the value the key has", function()
		receive({ cargo = "b1" })

		useClientState("cargo", onChange)

		expect(calls).toEqual({ { value = "b1" } })
	end)

	it("calls back at once without a value when the key has none yet", function()
		useClientState("cargo", onChange)

		expect(calls).toEqual({ {} })
	end)

	it("calls back on every change of its key and of no other", function()
		useClientState("cargo", onChange)

		receive({ cargo = "b1" })
		receive({ pen = { "b2" } })
		receive({ cargo = "b3" })

		expect(calls).toEqual({ {}, { value = "b1" }, { value = "b3" } })
	end)

	it("stops calling back once the connection it returned is disconnected", function()
		local connection = useClientState("cargo", onChange)

		connection:Disconnect()
		receive({ cargo = "b1" })

		expect(calls).toEqual({ {} })
	end)

	it("throws on a key that is not in StateKeys", function()
		expect(function()
			useClientState("coins", onChange)
		end).toThrow("coins")
	end)
end)
