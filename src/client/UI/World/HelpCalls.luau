--!strict
-- HelpCalls: whether somebody near needs a Calm that the player can go and give now, on the screen or behind
-- them. HelpMarks, which looks for them, says so here, and the goal of helping a friend (Controllers/GoalControls) is asked for only then (spec 010).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Packages = require(ReplicatedStorage.Shared.Types.Packages)

local HelpCalls = {}

-- Written only by `set`.
local isCalled = false
local listeners: { () -> () } = {}

-- Whether somebody needs the player now.
function HelpCalls.isCalled(): boolean
	return isCalled
end

-- Says whether somebody does.
function HelpCalls.set(value: boolean)
	if value == isCalled then
		return
	end
	isCalled = value
	for _, listener in table.clone(listeners) do
		listener()
	end
end

-- Calls `look` each time that changes, for as long as `trove` lives.
function HelpCalls.follow(trove: Packages.Trove, look: () -> ())
	table.insert(listeners, look)
	trove:Add(function()
		local index = table.find(listeners, look)
		if index then
			table.remove(listeners, index)
		end
	end)
end

return HelpCalls
