--!strict
-- BeastFsm: the allowed lifecycle transitions of a beast, as a pure table lookup.
local Beast = require(script.Parent.Parent.Types.Beast)

export type State = Beast.State
export type Event = Beast.Event

local BeastFsm = {}

-- A missing entry is a refused transition, so the service can reject it.
-- Every row is frozen too, so that no caller can add a transition. `Gone → Respawned` stays
-- unused: a captured beast's spot refills with a new beast (decision D56).
local function row(entries: { [Event]: State }): { [Event]: State }
	return table.freeze(entries)
end
local TRANSITIONS: { [State]: { [Event]: State } } = {
	Sleeping = row({ Captured = "Carried", Vanished = "Gone" }),
	Carried = row({ Delivered = "Penned", Escaped = "Loose", Cancelled = "Gone" }),
	Loose = row({ Caught = "Carried", Expired = "Gone" }),
	Penned = row({}),
	Gone = row({ Respawned = "Sleeping" }),
}
table.freeze(TRANSITIONS)

-- Returns the state after `event`, or nil when the table has no such transition.
function BeastFsm.next(state: State, event: Event): State?
	return TRANSITIONS[state][event]
end

return BeastFsm
