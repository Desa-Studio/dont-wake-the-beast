--!strict
-- What the server says of the other goals for who did every one that goes between two of the list (spec 013), so that
-- a test reads the list alone.
local Goals = require(game:GetService("ReplicatedStorage").Shared.Config.Goals)
local Goal = require(game:GetService("ReplicatedStorage").Shared.Types.Goal)

-- Returns a new tally on every call, with the marks `more` too.
return function(more: { string }?): Goal.Tally
	local big = {}
	for _, goal in Goals.Big do
		if goal.After then
			big[goal.Id] = true
		end
	end
	for _, id in more or {} do
		big[id] = true
	end
	return { big = big, giant = false, errands = 0, count = 0 }
end
