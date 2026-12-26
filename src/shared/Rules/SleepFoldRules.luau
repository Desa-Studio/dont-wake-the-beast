--!strict
-- SleepFoldRules: which Sleep bars of a big cart show whole on a phone, where all of them are too many to
-- read (spec 007, J2): the restless and awake ones with the lowest meter, and the rest in one.
local SleepRules = require(script.Parent.SleepRules)

-- What shows: the places in the cargo of the bars that show whole, in its order; and, of the rest, how many
-- there are and the lowest meter. A rest of 0 has a meter of 0.
export type Fold = { read whole: { number }, read rest: number, read restMeter: number }

local SleepFoldRules = {}

-- Folds the bars that hold `meters` into at most `most` whole ones, restless or awake, the lowest first to
-- have a place. That of `first`, if any, has one before them all, whatever it holds.
function SleepFoldRules.fold(meters: { number }, most: number, first: number?): Fold
	local restless: { number } = {}
	for index, meter in meters do
		if index == first or SleepRules.stateOf(meter) ~= "Asleep" then
			table.insert(restless, index)
		end
	end
	table.sort(restless, function(a: number, b: number): boolean
		if a == first or b == first then
			return a == first and b ~= first
		end
		return if meters[a] == meters[b] then a < b else meters[a] < meters[b]
	end)
	local whole = table.move(restless, 1, math.min(most, #restless), 1, {})
	table.sort(whole)
	local rest, restMeter = 0, math.huge
	for index, meter in meters do
		if table.find(whole, index) == nil then
			rest += 1
			restMeter = math.min(restMeter, meter)
		end
	end
	return { whole = whole, rest = rest, restMeter = if rest > 0 then restMeter else 0 }
end

return SleepFoldRules
