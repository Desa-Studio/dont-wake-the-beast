--!strict
-- PartMotion: how a moving part of a model stands at a given time (Types/TreadmillModel): turned round its
-- pivot, swinging about it, or shifted up and down.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TreadmillModel = require(ReplicatedStorage.Shared.Types.TreadmillModel)

type Moving = TreadmillModel.Moving

local AXES: { [string]: Vector3 } = {
	spinX = Vector3.xAxis,
	spinY = Vector3.yAxis,
	spinZ = Vector3.zAxis,
	rockX = Vector3.xAxis,
	rockY = Vector3.yAxis,
	rockZ = Vector3.zAxis,
}
table.freeze(AXES)

local PartMotion = {}

-- Returns where the part of `moving` is from the origin of its model after `seconds`.
function PartMotion.at(moving: Moving, seconds: number): CFrame
	local pivot = moving.Pivot
	local rest = CFrame.new(moving.Mesh.Offset - pivot)
	local swing = math.sin(2 * math.pi * (moving.Speed * seconds + moving.Phase))
	if moving.Motion == "bob" then
		return CFrame.new(pivot + Vector3.new(0, moving.Amp * swing, 0)) * rest
	end
	local isSpin = string.sub(moving.Motion, 1, 4) == "spin"
	local degrees = moving.Amp * if isSpin then seconds else swing
	return CFrame.new(pivot)
		* CFrame.fromAxisAngle(AXES[moving.Motion], math.rad(degrees % 360))
		* rest
end

return PartMotion
