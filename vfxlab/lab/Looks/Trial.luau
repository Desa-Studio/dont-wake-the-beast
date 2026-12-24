--!strict
-- Trial: the same order given to an agent without the skill, drawn with its own numbers, to put beside Birth.
local Kit = require(script.Parent.Parent.Kit)

return function(folder: Folder, options: Kit.Options): Kit.Look
	local at = options.at.Position + Vector3.new(0, 1.5, 0)
	local low = options.low
	local color = if low then Color3.fromRGB(196, 244, 255) else Color3.fromRGB(120, 230, 255)
	local beam = Kit.piece(folder, Enum.PartType.Cylinder, color, low)
	local host = Kit.host(folder, CFrame.new(at), Vector3.new(4, 2, 4))
	local burst = Kit.emitter(host, Kit.SPARKLE, {
		Color = ColorSequence.new(Color3.new(1, 1, 1), color),
		Lifetime = NumberRange.new(0.8, 1.1),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.4),
			NumberSequenceKeypoint.new(0.2, 2.2),
			NumberSequenceKeypoint.new(1, 0),
		}),
		Speed = NumberRange.new(18, 34),
		SpreadAngle = Vector2.new(70, 70),
		Acceleration = Vector3.new(0, -30, 0),
		Drag = 2,
		LightEmission = 0.8,
	})
	return {
		lead = 0.35,
		seconds = 5.4,
		cues = if low then {} else { { at = 0, emitter = burst, count = 24 } },
		streams = {},
		step = function(t: number)
			local rise = math.clamp(t / 0.35, 0, 1)
			local settle = math.clamp((t - 0.35) / 2.15, 0, 1)
			local width = Kit.lerp(5, 1.4, settle) + 0.35 * math.sin(t * math.pi) * settle
			local height = math.max(0.1, 90 * rise)
			beam.Size = Vector3.new(height, width, width)
			beam.Transparency = if t < 0 then 1 else 0.45
			beam.CFrame = CFrame.new(at + Vector3.new(0, 6 + height / 2, 0))
				* CFrame.Angles(0, 0, math.pi / 2)
		end,
	}
end
