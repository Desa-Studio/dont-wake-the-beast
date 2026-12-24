--!strict
-- Birth: a Crystal beast is born: the column, a ring and chips of ice.
local Kit = require(script.Parent.Parent.Kit)
local column = require(script.Parent.Column)

return function(folder: Folder, options: Kit.Options): Kit.Look
	local colors = Kit.Colors.Crystal
	local show = column(folder, options.at, colors, options.low, 5)
	local ring = Kit.ring(folder, options.at, 14, 1.8, colors[2], 70)
	local deep = Kit.ring(folder, options.at, 11, 1.2, colors[3], -50)
	local host = Kit.host(folder, options.at + Vector3.new(0, 2, 0), Vector3.new(4, 2, 4))
	local chips = Kit.emitter(host, Kit.SQUARE, {
		Color = ColorSequence.new(colors[1], colors[3]),
		Lifetime = NumberRange.new(0.5, 0.8),
		Size = Kit.sequence(0.9, 0.7, 0),
		Squash = NumberSequence.new(1.2),
		Speed = NumberRange.new(24, 38),
		SpreadAngle = Vector2.new(70, 70),
		Acceleration = Vector3.new(0, -30, 0),
		Drag = 3,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
	})
	return {
		lead = 0.35,
		seconds = 5.4,
		cues = if options.low then {} else { { at = 0, emitter = chips, count = 14 } },
		streams = {},
		step = function(t: number, eye: Vector3)
			show(t, eye)
			ring((t - 0.03) / 0.7)
			if not options.low then
				deep((t - 0.12) / 0.8)
			end
		end,
	}
end
