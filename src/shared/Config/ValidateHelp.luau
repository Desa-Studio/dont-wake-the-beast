--!strict
-- ValidateHelp: checks the numbers of helping another player and of a beast taken up from the ground before
-- the server starts. ValidateProgress.all calls `all`.
local Help = require(script.Parent.Help)
local Trip = require(script.Parent.Trip)

local ValidateHelp = {}

-- Returns one line per problem of `help` and of what goes with it in `trip`, empty when they have none.
function ValidateHelp.all(help: Help.HelpConfig, trip: Trip.TripConfig): { string }
	local problems: { string } = {}
	-- Reason: read by the names of its own fields, and a broken config holds any type.
	for name, value: unknown in help :: any do
		if type(value) ~= "number" or not (value > 0 and value < math.huge) then
			table.insert(problems, `help: {name} is not a number above 0`)
		end
	end
	table.sort(problems)
	if #problems > 0 then
		return problems
	end
	if help.KeepStuds < trip.CalmDistance then
		table.insert(problems, "help: KeepStuds is less than CalmDistance of the trip")
	end
	if help.KeepSeconds < trip.LagSeconds then
		table.insert(problems, "help: KeepSeconds is less than LagSeconds")
	end
	if help.SeeStuds < help.KeepStuds then
		table.insert(problems, "help: SeeStuds is less than KeepStuds")
	end
	if trip.LooseSleepLeast > trip.LooseSleep then
		table.insert(problems, "trip: LooseSleepLeast is more than LooseSleep")
	end
	return problems
end

return ValidateHelp
