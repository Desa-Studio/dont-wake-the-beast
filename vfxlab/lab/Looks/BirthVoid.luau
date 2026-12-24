--!strict
-- BirthVoid: Birth with two ideas of docs/vfx/videos.md, to put beside it: nothing at all for a tenth of a
-- second before the hit, and small rings that light up one over the other along the column.
local Kit = require(script.Parent.Parent.Kit)
local column = require(script.Parent.Column)

return function(folder: Folder, options: Kit.Options): Kit.Look
	local colors = Kit.Colors.Crystal
	local show = column(folder, options.at, colors, options.low, 5, 0.1)
	local ring = Kit.ring(folder, options.at, 14, 1.8, colors[2], 70)
	local deep = Kit.ring(folder, options.at, 10.5, 1.2, colors[3], -50)
	local rising = {}
	for index = 1, 3 do
		local at = options.at + Vector3.new(0, 8 * index, 0)
		rising[index] = Kit.ring(folder, at, 7.5 - index, 0.9, colors[1], 40)
	end
	local host = Kit.host(folder, options.at + Vector3.new(0, 2, 0), Vector3.new(4, 2, 4))
	local chips = Kit.emitter(host, Kit.SQUARE, {
		Color = ColorSequence.new(colors[1], colors[3]),
		Lifetime = NumberRange.new(0.5, 0.8),
		Size = Kit.sequence(0.6, 0.5, 0),
		Squash = NumberSequence.new(1),
		Speed = NumberRange.new(24, 38),
		SpreadAngle = Vector2.new(70, 70),
		Acceleration = Vector3.new(0, -30, 0),
		Drag = 3,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
	})
	return {
		lead = 0.45,
		seconds = 5.4,
		cues = if options.low then {} else { { at = 0, emitter = chips, count = 14 } },
		streams = {},
		step = function(t: number, eye: Vector3)
			show(t, eye)
			ring((t - 0.03) / 0.7)
			deep((t - 0.12) / 0.8)
			for index, one in rising do
				one((t - 0.05 - 0.09 * index) / 0.5)
			end
		end,
	}
end
