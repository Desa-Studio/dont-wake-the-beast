--!strict
-- Actions: every action a client can ask the server for. NetRouter refuses any name that is not
-- declared here, and checks each call against what its entry says.
local Schema = require(script.Parent.Schema)

export type Action = {
	-- The arguments the action takes; a payload with any other key is refused.
	read args: Schema.Fields,
	-- { capacity, seconds }: a burst of `capacity` calls per player, refilled over `seconds`.
	read rate: { number },
	-- Whether it changes state: such an action needs an opId and never runs twice for the same one.
	read mutating: boolean,
}

local Actions: { [string]: Action } = {
	Ping = { args = {}, rate = { 5, 5 }, mutating = false },
	-- Holding next to a beast: start, then finish once the hold is complete, or cancel.
	CaptureStart = { args = { beastId = Schema.id() }, rate = { 4, 2 }, mutating = true },
	CaptureFinish = { args = { beastId = Schema.id() }, rate = { 4, 2 }, mutating = true },
	CaptureCancel = { args = {}, rate = { 4, 2 }, mutating = false },
	-- Calms the player's own cargo, or helps the player with `targetUserId`; spends a charge.
	CalmStart = {
		args = { targetUserId = Schema.optional(Schema.int(1, 2 ^ 53)) },
		rate = { 2, 2 },
		mutating = true,
	},
	CalmCancel = { args = {}, rate = { 4, 2 }, mutating = false },
	-- Turns Sprint on or off.
	SprintSet = { args = { on = Schema.bool() }, rate = { 10, 2 }, mutating = false },
}

for _, action in Actions do
	table.freeze(action.args)
	table.freeze(action.rate)
	table.freeze(action)
end
table.freeze(Actions)

return Actions
