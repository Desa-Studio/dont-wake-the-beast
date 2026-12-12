--!strict
-- BeastFsm: the allowed lifecycle transitions of a beast, as a pure table lookup.
local Beast = require(script.Parent.Parent.Types.Beast)

export type State = Beast.State
export type Event = Beast.Event

local BeastFsm = {}

-- A missing entry is a refused transition, so the service can reject it.
local TRANSITIONS: { [State]: { [Event]: State } } = {
	Sleeping = { Captured = "Carried" },
	Carried = { Delivered = "Penned", Escaped = "Loose", Cancelled = "Gone" },
	Loose = { Caught = "Carried", Expired = "Gone" },
	Penned = {},
	Gone = { Respawned = "Sleeping" },
}
table.freeze(TRANSITIONS)

-- Returns the state after `event`, or nil when the table has no such transition.
function BeastFsm.next(state: State, event: Event): State?
	return TRANSITIONS[state][event]
end

return BeastFsm
