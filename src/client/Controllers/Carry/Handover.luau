--!strict
-- Handover: whether a beast that is not in the arms of its carrier any more was delivered, as this client
-- can tell. The server takes the model out of the world in the same step that it pens the beast, so what
-- comes here is a Carried beast that is gone. Only Carry/Follow uses it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)

-- How far out of a delivery zone, in studs, its carrier may be drawn when the server says so: they have
-- walked on in the meantime.
local MARGIN = 6

local Handover = {}

local function isAtDelivery(position: Vector3): boolean
	local point = { x = position.X, z = position.Z }
	for index = 1, WorldConfig.PlotCount do
		local zone = WorldLayout.plot(index).delivery
		local reach = { x = zone.size.x + 2 * MARGIN, z = zone.size.z + 2 * MARGIN }
		if WorldLayout.inRectangle(point, zone.center, reach) then
			return true
		end
	end
	return false
end

-- Whether the beast of `model` was delivered by the carrier whose root is `root`.
function Handover.isDelivered(model: Model, root: BasePart): boolean
	if model:GetAttribute("State") == "Penned" then
		return true
	end
	return not model:IsDescendantOf(game) and isAtDelivery(root.Position)
end

return Handover
