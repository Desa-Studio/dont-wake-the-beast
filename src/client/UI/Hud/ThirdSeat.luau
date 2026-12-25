--!strict
-- ThirdSeat: who has the third place of the row of buttons of a phone. At home it shows three buttons at
-- most (spec 005): the shop and the menu always, and the index, which gives its place up while the parked
-- cart or the treadmill beside the player offers theirs, or stops them. Each says so here in the moment it changes, so
-- that two never share the place.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Packages = require(ReplicatedStorage.Shared.Types.Packages)

local ThirdSeat = {}

-- Who offers something now, and who wants to know.
local offers: { [string]: boolean } = {}
local listeners: { () -> () } = {}

-- Whether the place is somebody else's than the index.
function ThirdSeat.isTaken(): boolean
	return next(offers) ~= nil
end

-- Says whether the screen `name` offers its button now.
function ThirdSeat.offer(name: string, isOffering: boolean)
	local value = if isOffering then true else nil
	if offers[name] == value then
		return
	end
	offers[name] = value
	for _, listener in table.clone(listeners) do
		listener()
	end
end

-- Calls `look` now and each time the place may change hands, for as long as `trove` lives.
function ThirdSeat.follow(trove: Packages.Trove, look: () -> ())
	table.insert(listeners, look)
	trove:Add(function()
		local index = table.find(listeners, look)
		if index then
			table.remove(listeners, index)
		end
	end)
	look()
end

return ThirdSeat
