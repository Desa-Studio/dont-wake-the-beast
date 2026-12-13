--!strict
-- Tests for ClientState: the last value the server sent for each key, and who hears about it.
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

-- One firing of a `changed` signal; `value` is absent when the key was cleared.
type Change = { value: unknown }

local ClientState: ClientContext.ClientState
local Log: typeof(require(ReplicatedStorage.Shared.Infra.Log))
-- What ClientState handed to the transport: where a message from the server comes in.
local deliver: ((payload: unknown) -> ())?
local listening: boolean

local function boot()
	local deps: ClientContext.ClientDeps = {
		net = {
			invokeAction = function(): unknown
				return nil
			end,
			onState = function(listener: (payload: unknown) -> ())
				deliver, listening = listener, true
				return function()
					listening = false
				end
			end,
			onNotice = function()
				return function() end
			end,
		},
	}
	Lifecycle.run({ ClientState }, deps)
end

-- Delivers what the server would send through the State remote.
local function receive(payload: unknown)
	assert(deliver, "expected ClientState to listen on the transport")
	deliver(payload)
end

-- Collects every firing of the `changed` signal of `key`.
local function record(key: string): { Change }
	local seen: { Change } = {}
	ClientState.changed(key):Connect(function(value: unknown)
		table.insert(seen, { value = value })
	end)
	return seen
end

beforeEach(function()
	-- The module keeps its state in the module, so every test loads a fresh copy.
	jest.resetModules()
	Log = require(ReplicatedStorage.Shared.Infra.Log)
	ClientState = require(StarterPlayer.StarterPlayerScripts.Client.State.ClientState)
	deliver = nil
	listening = false
	boot()
end)

describe("ClientState on a message", function()
	it("fires changed only for the keys in the message", function()
		local cargo = record("cargo")
		local pen = record("pen")

		receive({ values = { cargo = "b1" }, cleared = {} })

		expect(cargo).toEqual({ { value = "b1" } })
		expect(pen).toEqual({})
	end)

	it("keeps the last value of each key", function()
		receive({ values = { cargo = "b1", pen = { "b2" } }, cleared = {} })
		receive({ values = { cargo = "b3" }, cleared = {} })

		expect(ClientState.get("cargo")).toBe("b3")
		expect(ClientState.get("pen")).toEqual({ "b2" })
	end)

	it("has no value for a key the server never sent", function()
		expect(ClientState.get("cargo")).toBeNil()
	end)

	it("drops the value of a cleared key and fires its change", function()
		receive({ values = { cargo = "b1", pen = { "b2" } }, cleared = {} })
		local cargo = record("cargo")
		local pen = record("pen")

		receive({ values = {}, cleared = { "cargo" } })

		expect(ClientState.get("cargo")).toBeNil()
		expect(cargo).toEqual({ {} })
		expect(pen).toEqual({})
	end)
end)

describe("ClientState on a message with several keys or none it knows", function()
	it("has stored every value of the message when the first listener runs", function()
		local penSeen: unknown = nil
		ClientState.changed("cargo"):Connect(function()
			penSeen = ClientState.get("pen")
		end)

		receive({ values = { cargo = "b1", pen = { "b2" } }, cleared = {} })

		expect(penSeen).toEqual({ "b2" })
	end)

	it("ignores a payload that is not a state message, and logs it", function()
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)
		receive({ values = { cargo = "b1" }, cleared = {} })
		local cargo = record("cargo")

		receive(nil)
		receive("cargo")
		receive({ values = { cargo = "b2" } })
		receive({ cleared = { "cargo" } })

		expect(ClientState.get("cargo")).toBe("b1")
		expect(cargo).toEqual({})
		expect(warn).toHaveBeenCalledTimes(4)
	end)

	it("skips a key that is not in StateKeys", function()
		local cargo = record("cargo")

		receive({ values = { gems = 5, cargo = "b1" }, cleared = { "rubies" } })

		expect(cargo).toEqual({ { value = "b1" } })
	end)
end)

describe("ClientState edge cases of a message", function()
	it("a key cleared before it ever had a value fires nothing", function()
		-- The server lists as cleared a key that was set and cleared before its first message.
		local fullPen = record("fullPen")
		local coins = record("coins")

		receive({ values = { coins = 5 }, cleared = { "fullPen" } })

		expect(fullPen).toEqual({})
		expect(coins).toEqual({ { value = 5 } })
	end)

	it("keeps an empty pen as an empty table", function()
		local pen = record("pen")

		receive({ values = { pen = {} }, cleared = {} })

		expect(ClientState.get("pen")).toEqual({})
		expect(pen).toEqual({ { value = {} } })
	end)
end)

describe("ClientState for its readers", function()
	it("throws on a key that is not in StateKeys", function()
		expect(function()
			ClientState.get("gems")
		end).toThrow("gems")
		expect(function()
			ClientState.changed("gems")
		end).toThrow("gems")
	end)

	it("listens to the transport once it starts", function()
		expect(listening).toBe(true)
	end)
end)

describe("ClientState keys of the trip", function()
	it("reads the keys the trip publishes", function()
		for _, key in { "trip", "calmCharges", "calm", "plot" } do
			expect(ClientState.get(key)).toBeNil()
		end
	end)
end)
