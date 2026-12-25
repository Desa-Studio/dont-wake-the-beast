--!strict
-- CameraStops: what keeps the camera from going behind a piece of the map, by piece: boxes round it, that
-- LandmarkView does not draw. The camera of Roblox only comes closer for what is opaque and solid, and the
-- pieces are only seen. Written by `py -m mapgen.stops`: do not edit it.
local MapPiece = require(script.Parent.Parent.Types.MapPiece)

local function stop(center: Vector3, size: Vector3): MapPiece.Solid
	return table.freeze({ Center = center, Size = size })
end

local HillBack: { MapPiece.Solid } = {
	stop(Vector3.new(-136, 2.75, 56), Vector3.new(96, 5.5, 12)),
	stop(Vector3.new(-74, 3.25, 56), Vector3.new(28, 6.5, 12)),
	stop(Vector3.new(-2, 2.75, 54), Vector3.new(116, 5.5, 8)),
	stop(Vector3.new(94, 3.75, 56), Vector3.new(76, 7.5, 12)),
	stop(Vector3.new(158, 3.25, 54), Vector3.new(52, 6.5, 8)),
	stop(Vector3.new(-50, 2.75, 60), Vector3.new(20, 5.5, 4)),
	stop(Vector3.new(-36, 5.75, 68), Vector3.new(8, 11.5, 20)),
	stop(Vector3.new(-8, 2.75, 60), Vector3.new(48, 5.5, 4)),
	stop(Vector3.new(20, 5.25, 68), Vector3.new(8, 10.5, 20)),
	stop(Vector3.new(38, 2.75, 60), Vector3.new(28, 5.5, 4)),
	stop(Vector3.new(54, 3.25, 60), Vector3.new(4, 6.5, 4)),
	stop(Vector3.new(138, 2.75, 60), Vector3.new(12, 5.5, 4)),
	stop(Vector3.new(148, 5.25, 66), Vector3.new(8, 10.5, 16)),
	stop(Vector3.new(168, 2.75, 60), Vector3.new(32, 5.5, 4)),
	stop(Vector3.new(-112, 5.25, 66), Vector3.new(144, 10.5, 8)),
	stop(Vector3.new(-8, 5.75, 68), Vector3.new(48, 11.5, 12)),
	stop(Vector3.new(30, 5.25, 70), Vector3.new(12, 10.5, 16)),
	stop(Vector3.new(42, 2.75, 64), Vector3.new(12, 5.5, 4)),
	stop(Vector3.new(96, 5.75, 68), Vector3.new(96, 11.5, 12)),
	stop(Vector3.new(168, 5.25, 68), Vector3.new(32, 10.5, 12)),
	stop(Vector3.new(42, 5.75, 72), Vector3.new(12, 11.5, 12)),
	stop(Vector3.new(-114, 5.25, 72), Vector3.new(140, 10.5, 4)),
	stop(Vector3.new(-42, 5.75, 74), Vector3.new(4, 11.5, 8)),
	stop(Vector3.new(-172, 5.25, 76), Vector3.new(24, 10.5, 4)),
	stop(Vector3.new(-152, 7.75, 76), Vector3.new(16, 15.5, 4)),
	stop(Vector3.new(-136, 4.75, 76), Vector3.new(16, 9.5, 4)),
	stop(Vector3.new(-116, 7.75, 76), Vector3.new(24, 15.5, 4)),
	stop(Vector3.new(-100, 5.25, 76), Vector3.new(8, 10.5, 4)),
	stop(Vector3.new(-92, 7.75, 76), Vector3.new(8, 15.5, 4)),
	stop(Vector3.new(-86, 5.25, 76), Vector3.new(4, 10.5, 4)),
	stop(Vector3.new(-70, 7.75, 76), Vector3.new(28, 15.5, 4)),
	stop(Vector3.new(-50, 5.75, 76), Vector3.new(12, 11.5, 4)),
	stop(Vector3.new(-30, 5.75, 76), Vector3.new(4, 11.5, 4)),
	stop(Vector3.new(-22, 8.25, 76), Vector3.new(12, 16.5, 4)),
	stop(Vector3.new(0, 5.25, 76), Vector3.new(32, 10.5, 4)),
	stop(Vector3.new(58, 5.75, 76), Vector3.new(20, 11.5, 4)),
	stop(Vector3.new(70, 8.25, 76), Vector3.new(4, 16.5, 4)),
	stop(Vector3.new(82, 5.75, 76), Vector3.new(20, 11.5, 4)),
	stop(Vector3.new(106, 8.25, 76), Vector3.new(28, 16.5, 4)),
	stop(Vector3.new(134, 5.75, 76), Vector3.new(28, 11.5, 4)),
	stop(Vector3.new(158, 7.75, 76), Vector3.new(20, 15.5, 4)),
	stop(Vector3.new(176, 4.75, 76), Vector3.new(16, 9.5, 4)),
}
table.freeze(HillBack)

local CameraStops: { [string]: { MapPiece.Solid } } = { HillBack = HillBack }
table.freeze(CameraStops)

return CameraStops
