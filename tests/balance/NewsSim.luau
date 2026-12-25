--!strict
-- NewsSim: when the simulated player sees each thing for the first time, and how long it goes without anything
-- new (spec 011, AE): a species, a biome or a rebirth, which brings a treadmill. What luck brings, like a
-- mutation, is not here.
local ProgressSim = require(script.Parent.ProgressSim)

-- A stretch with nothing new, from one thing to the next, in seconds of the game.
export type Gap = { read from: number, read to: number, read after: string, read before: string }

local NEWS: { [string]: boolean } = { delivered = true, biome = true, rebirth = true }
table.freeze(NEWS)

local NewsSim = {}

-- The stretches between each new thing of `events` and the next, in order.
function NewsSim.gaps(events: { ProgressSim.Event }): { Gap }
	local seen: { [string]: boolean }, gaps = {}, {} :: { Gap }
	local from, after = 0, "start"
	for _, event in events do
		-- A delivery says the species first, then its mutation and its size.
		local name = `{event.kind} {string.split(event.detail, " ")[1]}`
		if NEWS[event.kind] and not seen[name] then
			seen[name] = true
			table.insert(gaps, { from = from, to = event.at, after = after, before = name })
			from, after = event.at, name
		end
	end
	return gaps
end

-- The longest of `gaps` whose middle is from `from` to `to`; nil without any.
function NewsSim.longest(gaps: { Gap }, from: number, to: number): Gap?
	local longest: Gap? = nil
	for _, gap in gaps do
		local middle = (gap.from + gap.to) / 2
		if middle >= from and middle < to then
			if longest == nil or gap.to - gap.from > longest.to - longest.from then
				longest = gap
			end
		end
	end
	return longest
end

return NewsSim
