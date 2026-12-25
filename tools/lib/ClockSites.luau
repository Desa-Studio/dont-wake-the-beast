--!strict
-- Where tools/clocked puts the clock (tests/perf/Clock.luau): in the place of every label of the
-- MicroProfiler of a file. No files here: it takes the text and returns the new one.
local ClockSites = {}

-- The name the clock has in a file, which none of ours has.
local NAME = "CLOCKED_COPY"
-- The engine refuses GetService in a step of the simulation (BindToSimulation), so the clock is
-- required once, as the file loads.
local REQUIRED = `local {NAME} = require(game:GetService("ReplicatedStorage").Shared.Clock)`

-- What the client gets before anything else (ReplicatedFirst): there is no clock yet, and asking for it would
-- keep the whole client from starting.
local FIRST = "src/first/"

-- Returns `source`, of the file at `path` from the root of the repository, with the clock in the place of its
-- labels, and how many it has; one of src/first stays as it is, without a clock. Every line stays where
-- it was: what the copy reports is where the repository has it.
function ClockSites.stamp(source: string, path: string): (string, number)
	if string.sub(path, 1, #FIRST) == FIRST then
		return source, 0
	end
	local stamped, found = string.gsub(source, "debug%.profilebegin%(", `{NAME}.enter(`)
	if found == 0 then
		return source, 0
	end
	stamped = string.gsub(stamped, "debug%.profileend%(%)", `{NAME}.leave()`)
	-- On the line of the first statement, after the directives and the comments of the head.
	local from = 1
	while true do
		local _, last = string.find(stamped, "^[^\n]*\n", from)
		if last == nil or string.match(stamped, "^%s*%-%-", from) == nil then
			break
		elseif string.match(stamped, "^%s*%-%-%[=*%[", from) then
			error("a block comment at the head: the clock would go inside it")
		end
		from = last + 1
	end
	return string.sub(stamped, 1, from - 1) .. REQUIRED .. " " .. string.sub(stamped, from), found
end

return ClockSites
