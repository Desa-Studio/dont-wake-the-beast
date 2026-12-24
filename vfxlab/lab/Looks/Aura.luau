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
		if options.low then
			-- Only the colour of its model.
		elseif name == "Shadow" then
			stream(
				4,
				Kit.emitter(host, Kit.SMOKE, {
					Color = ColorSequence.new(Color3.fromRGB(80, 40, 130), colors[3]),
					Lifetime = NumberRange.new(1, 1.4),
					Size = Kit.sequence(1, 2, 2.6),
					Transparency = Kit.sequence(1, 0.35, 0.6, 1),
					Speed = NumberRange.new(1, 2),
					Acceleration = Vector3.new(0, 1.5, 0),
					Rotation = NumberRange.new(0, 360),
					RotSpeed = NumberRange.new(-30, 30),
				})
			)
			stream(
				2,
				Kit.emitter(host, Kit.SPARKLE, {
					Color = ColorSequence.new(colors[1], colors[2]),
					Lifetime = NumberRange.new(0.5),
					Size = Kit.sequence(0, 0.8, 0),
					Speed = NumberRange.new(2, 3),
					LightEmission = 1,
					ZOffset = 1,
				})
			)
		else
			local isGold = name == "Golden"
			stream(
				if isGold then 3 else 4,
				Kit.emitter(host, Kit.SPARKLE, {
					Color = ColorSequence.new(colors[1], colors[2]),
					Lifetime = if isGold
						then NumberRange.new(0.5, 0.8)
						else NumberRange.new(0.4, 0.6),
					Size = Kit.sequence(0, if isGold then 1.6 else 1.2, 0),
					Speed = NumberRange.new(if isGold then 0.5 else 1),
					LightEmission = 0.6,
					ZOffset = 1.5,
				})
			)
		end
		return { lead = 0, seconds = 6, cues = {}, streams = streams, step = function() end }
	end
end
