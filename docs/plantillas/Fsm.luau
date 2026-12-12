--!strict
-- ExampleFsm: <one line saying whose states these are>.
-- Template for a pure state machine in src/shared/Rules/<Name>Fsm.luau.

-- Decide: the states, as a union of string literals.
export type State = "asleep" | "restless" | "awake"
-- Decide: the events that can move it.
export type Event = "bumped" | "calmed" | "timedOut"

local ExampleFsm = {}

-- Decide: every allowed transition, and nothing else. A missing entry is a refused transition.
local TRANSITIONS: { [State]: { [Event]: State } } = {
	asleep = { bumped = "restless" },
	restless = { calmed = "asleep", timedOut = "awake" },
	awake = {},
}
table.freeze(TRANSITIONS)

-- Returns the state after `event`, or nil when the table has no such transition.
function ExampleFsm.next(state: State, event: Event): State?
	return TRANSITIONS[state][event]
end

-- Returns true when `state` has no way out.
function ExampleFsm.isFinal(state: State): boolean
	return next(TRANSITIONS[state]) == nil
end

return ExampleFsm
