--!strict
-- BirthVoid: Birth with another way to come: a dark ring closes on the feet of the beast, there is nothing for a
-- tenth of a second, and then it hits.
local Kit = require(script.Parent.Parent.Kit)
local column = require(script.Parent.Column)

return function(folder: Folder, options: Kit.Options): Kit.Look
	local colors = Kit.Colors.Crystal
	local show = column(folder, options.at, colors, options.low, 5, 0.1)
	local ring = Kit.ring(folder, options.at, 14, 1.8, colors[2], 70)
	local deep = Kit.ring(folder, options.at, 10.5, 1.2, colors[3], -50)
	local closing = Kit.closing(folder, options.at, 13, 2.5, colors[3])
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
		lead = 0.55,
		seconds = 5.4,
		cues = if options.low then {} else { { at = 0, emitter = chips, count = 14 } },
		streams = {},
		step = function(t: number, eye: Vector3)
			show(t, eye)
			ring((t - 0.03) / 0.7)
			deep((t - 0.12) / 0.8)
			closing(Kit.part(t, -0.5, -0.1))
		end,
	}
end
