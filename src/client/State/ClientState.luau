--!strict
-- ClientState: the player's own state as the server last sent it, one value per key of
-- Infra/StateKeys. Read-only for the interface: it changes only when a message arrives.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local StateKeys = require(ReplicatedStorage.Shared.Infra.StateKeys)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type ClientContext = ClientContext.ClientContext
type Signal<T...> = Packages.Signal<T...>

local SCOPE = "ClientState"

local ClientState = {}

ClientState.name = "ClientState"

local transport: Context.ClientTransport
local connections = Trove.new()
local values: { [string]: unknown } = {}
-- One signal per key of StateKeys; a key without a signal is not a key of the state.
local signals: { [string]: Signal<unknown> } = {}
for _, key in StateKeys do
	signals[key] = Signal.new()
end

-- Returns the signal of `key`, or throws when the key is not declared.
local function signalOf(key: string): Signal<unknown>
	local signal = signals[key]
	if not signal then
		error(`ClientState: the key "{key}" is not declared in Infra/StateKeys`, 3)
	end
	return signal
end

-- Reads what came over the wire as a state message, or returns nil when it is not one.
local function messageOf(payload: unknown): Context.StateMessage?
	if type(payload) ~= "table" then
		return nil
	end
	-- Reason: the payload crossed the wire; each field is checked before it is used.
	local fields = payload :: { [string]: unknown }
	if type(fields.values) ~= "table" or type(fields.cleared) ~= "table" then
		return nil
	end
	-- Reason: both fields are tables, and `apply` takes from them only the keys of StateKeys.
	return payload :: any
end

-- Stores what a message brings and then tells the listeners of each key it touched.
local function apply(payload: unknown)
	local message = messageOf(payload)
	if not message then
		Log.warn(SCOPE, "ignored a payload that is not a state message")
		return
	end
	local touched: { string } = {}
	for key, value in message.values do
		if signals[key] then
			values[key] = value
			table.insert(touched, key)
		end
	end
	for _, key in message.cleared do
		-- A key set and cleared before the server's first message arrives cleared without ever
		-- having had a value here: nothing changed for its listeners.
		if signals[key] and values[key] ~= nil then
			values[key] = nil
			table.insert(touched, key)
		end
	end
	-- Fired after every value is in place: a listener that reads another key of the same message
	-- sees its new value.
	for _, key in touched do
		signals[key]:Fire(values[key])
	end
end

-- Stores the client's end of the wire. Must not yield.
function ClientState.init(ctx: ClientContext)
	transport = ctx.deps.net
end

-- Starts listening to the state messages of the server.
function ClientState.start()
	local stopListening = transport.onState(apply)
	connections:Add(function()
		stopListening()
	end)
end

-- Returns the last value the server sent for `key`, or nil when it has none. Throws on a key
-- that is not in StateKeys.
function ClientState.get(key: string): unknown
	signalOf(key)
	return values[key]
end

-- Returns the signal that fires with the new value of `key` every time a message brings it.
-- Throws on a key that is not in StateKeys.
function ClientState.changed(key: string): Signal<unknown>
	return signalOf(key)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local module: ClientContext.ClientState = ClientState

return module
