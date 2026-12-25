--!strict
-- Steps: what the states of ScreenStates share: how the server's state reaches the client, and the trip
-- and the pens they show.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

type Values = { [string]: unknown }

-- One state of a screen: `seed` puts a harness that is already running in it, and `panel` is the one
-- that opens then. `shows` and `hides` are the names of the pieces the player must see and must not, or
-- whole texts from `Steps.text`: a state without a panel says at least one it shows. `on` are the devices that have it, all when absent.
-- `press` are the buttons the player presses once it is open, in order and half a second apart: a name,
-- or "Choice0.SellButton" for the button inside another piece. `pending` names the task that will fix a state that fails today: Layouts skips it.
export type State = {
	read name: string,
	read seed: (harness: ClientHarness.Harness) -> (),
	read panel: ClientContext.PanelName?,
	read shows: { string }?,
	read hides: { string }?,
	-- Pieces with no other of these over them, wherever each one is.
	read apart: { string }?,
	read on: { string }?,
	read press: { string }?,
	read pending: string?,
}

local PLOT = WorldLayout.plot(1)
local GATE = WorldLayout.gate("Swamp")

local Steps = {}

Steps.home = Vector3.new(PLOT.origin.x, 3, PLOT.origin.z)
Steps.treadmill = Vector3.new(PLOT.treadmill.x, 3, PLOT.treadmill.z)
-- Beside where the cart is parked, off every circle of a stand.
Steps.cart = Vector3.new(PLOT.cart.x + 5, 3, PLOT.cart.z)
Steps.barrier = Vector3.new(0, 3, GATE.center.z + GATE.size.z / 2 + 18)
-- Where ClientHarness puts its beasts, far from every plot.
Steps.wild = Vector3.new(3000, 3, 3000)

-- Sends `values` of the player's state the way the server does.
function Steps.push(harness: ClientHarness.Harness, values: Values)
	local listener = assert(harness.stateListener, "Steps: ClientState is not listening")
	listener({ values = values, cleared = {} })
end

-- The state of a player with `count` beasts in the biggest cart, or with it parked and nothing carried,
-- and `more` on top.
function Steps.trip(count: number, more: Values?): Values
	local cargo = {}
	for index = 1, count do
		local bar = { id = `b{index}`, species = "meadow_common", value = 90, at = 1000, rate = 0 }
		table.insert(cargo, bar)
	end
	local cage = { value = 100, at = 1000, rate = 0 }
	local mode = if count > 0 then "out" else "parked"
	local cart = { index = 5, slots = 6, mode = mode, cage = cage, cageMax = 300 }
	local values: Values = { plot = 1, trip = cargo, calmCharges = 2, cart = cart }
	for key, value in more or {} do
		values[key] = value
	end
	return values
end

-- What `shows` and `hides` call a piece that reads `text`, as Device.pieces names it.
function Steps.text(text: string): string
	return `"{text}"`
end

-- A pen with `count` beasts, one in two of them with a mutation.
function Steps.pen(count: number): { { species: string, mutation: string? } }
	local pen = {}
	for index = 1, count do
		local mutation = if index % 2 == 0 then "Golden" else nil
		table.insert(pen, { species = "meadow_rare", mutation = mutation })
	end
	return pen
end

return Steps
