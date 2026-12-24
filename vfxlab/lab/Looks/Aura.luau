--!strict
-- Aura: what a beast with a mutation lets out all the time. Recipe 5.
local Kit = require(script.Parent.Parent.Kit)

local BODY = Vector3.new(5, 3, 7)

return function(name: "Golden" | "Crystal" | "Shadow"): Kit.Builder
	return function(folder: Folder, options: Kit.Options): Kit.Look
		local colors = Kit.Colors[name]
		local host = Kit.host(folder, options.at + Vector3.new(0, 1.8, 0), BODY)
		local streams: { Kit.Stream } = {}
		local function stream(rate: number, emitter: ParticleEmitter)
			table.insert(streams, { from = 0, to = 1e6, rate = rate, emitter = emitter })
		end
		-- From the skin out: what is born inside the body is never seen.
		local function skin(texture: string, look: { [string]: any }): ParticleEmitter
			look.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
			look.EmissionDirection = Enum.NormalId.Top
			return Kit.emitter(host, texture, look)
		end
		if options.low then
			-- Only the colour of its model.
		elseif name == "Shadow" then
			stream(
				6,
				skin(Kit.SMOKE, {
					Color = ColorSequence.new(Color3.fromRGB(96, 44, 160), colors[3]),
					Lifetime = NumberRange.new(1.2, 1.8),
					Size = Kit.sequence(1.6, 3, 4),
					Transparency = Kit.sequence(1, 0.3, 0.55, 1),
					Speed = NumberRange.new(1.5, 3),
					SpreadAngle = Vector2.new(15, 15),
					Acceleration = Vector3.new(0, 1.5, 0),
					Rotation = NumberRange.new(0, 360),
					RotSpeed = NumberRange.new(-30, 30),
					ZOffset = 0.5,
				})
			)
			stream(
				3,
				skin(Kit.SPARKLE, {
					Color = ColorSequence.new(colors[1], colors[2]),
					Lifetime = NumberRange.new(0.6, 0.9),
					Size = Kit.sequence(0, 1.4, 0),
					Speed = NumberRange.new(2, 4),
					LightEmission = 1,
					ZOffset = 2.5,
				})
			)
		else
			local isGold = name == "Golden"
			stream(
				if isGold then 5 else 6,
				skin(Kit.SPARKLE, {
					Color = ColorSequence.new(colors[1], colors[2]),
					Lifetime = if isGold
						then NumberRange.new(0.8, 1.2)
						else NumberRange.new(0.5, 0.8),
					Size = Kit.sequence(0, if isGold then 2.6 else 2, 0),
					Speed = NumberRange.new(if isGold then 1.2 else 2),
					LightEmission = 0.5,
					Brightness = 2,
					ZOffset = 2.5,
					RotSpeed = NumberRange.new(-40, 40),
				})
			)
		end
		return { lead = 0, seconds = 6, cues = {}, streams = streams, step = function() end }
	end
end
