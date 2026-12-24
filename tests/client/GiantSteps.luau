--!strict
-- GiantSteps: what the specs of the giant share on the client: a giant as the server tells of it, and the
-- player beside it or far away.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Giant)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

type Harness = ClientHarness.Harness
type Values = { [string]: unknown }

local GiantSteps = {}

-- The Bull as the server tells of it: it woke up ten seconds before the clock of a new harness, with
-- `fields` over that.
function GiantSteps.view(fields: Values?): Values
	local view: Values = {
		name = "Bull",
		stirsAt = 975,
		wakesAt = 990,
		endsAt = 1050,
		goal = 25,
		bar = { value = 0, at = 1000, rate = 0 },
		calming = false,
		helped = 0,
	}
	for key, value in fields or {} do
		view[key] = value
	end
	return view
end

-- Tells the client of a giant, with `more` of the state of the player.
function GiantSteps.push(harness: Harness, fields: Values?, more: Values?)
	local values: Values = { giant = GiantSteps.view(fields) }
	for key, value in more or {} do
		values[key] = value
	end
	local listener = assert(harness.stateListener, "GiantSteps: ClientState is not listening")
	listener({ values = values, cleared = {} })
end

-- Where the first light of the Bull is, at the height of a character.
function GiantSteps.light(): Vector3
	local spot = Config.Places.Bull.Spots[1]
	return Vector3.new(spot.X, 3, spot.Y)
end

return GiantSteps
