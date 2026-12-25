--!strict
-- Risers: which stand-in of a pen stands for the beast that is still in the Dream Bed (BedView), so that nobody
-- sees it in both.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local WorldViews = require(ReplicatedStorage.Shared.Types.WorldViews)

local Risers = {}

-- Whether `part` stands for a beast like `riser`.
local function isLike(part: Instance, riser: WorldViews.Riser): boolean
	return part:GetAttribute("Species") == riser.species
		and part:GetAttribute("Mutation") == riser.mutation
		and part:GetAttribute(CreatureView.SizeAttribute) == riser.size
end

-- The one of `stands` that is `riser`: one the pen does not show yet, which `shown` tells, or one it does when
-- the riser was in the pen before.
function Risers.find(
	stands: { Instance },
	shown: { read [BasePart]: unknown },
	riser: WorldViews.Riser?
): Instance?
	local found: Instance? = nil
	for _, part in if riser then stands else {} do
		if part:IsA("BasePart") and riser and isLike(part, riser) then
			if shown[part] == nil then
				return part
			end
			found = part
		end
	end
	return if riser and riser.wasIn then found else nil
end

return Risers
