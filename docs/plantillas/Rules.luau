--!strict
-- ExampleRules: <one line saying which rule of the game this module decides>.
-- Template for src/shared/Rules/<Name>Rules.luau. Its tests go in tests/shared/Rules/<Name>Rules.spec.luau.

-- Decide: which Config module holds this rule's numbers. Rules never hard-code balance.
local Example = require(script.Parent.Parent.Config.Example)

-- Decide: one exported type per concept this module owns; reuse the ones in Types/ for the rest.
export type Roll = {
	read value: number,
	read doubled: boolean,
}

local ExampleRules = {}

-- Decide: time and randomness arrive as parameters (`now: number`, `rng: Random`), never read here.
-- Returns `value` multiplied by the configured factor.
function ExampleRules.double(value: number): number
	return value * Example.Factor
end

-- Decide: an expected failure is a returned value, not an error.
-- Rolls once with the caller's generator and reports whether the result was doubled.
function ExampleRules.roll(rng: Random, chance: number): Roll
	local doubled = rng:NextNumber() < chance
	local value = if doubled then ExampleRules.double(1) else 1
	return table.freeze({ value = value, doubled = doubled })
end

return ExampleRules
