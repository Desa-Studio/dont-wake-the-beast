--!strict
-- Ring: the wave of a hit along the ground, small and big. Recipe 3.
local Kit = require(script.Parent.Parent.Kit)

return function(radius: number, seconds: number, name: "Golden" | "Crystal" | "Shadow"): Kit.Builder
	return function(folder: Folder, options: Kit.Options): Kit.Look
		local colors = Kit.Colors[name]
		local ring = Kit.ring(folder, options.at, radius, radius * 0.12, colors[2], 70)
		local deep = Kit.ring(folder, options.at, radius * 0.7, radius * 0.08, colors[3], -50)
		return {
			lead = 0.3,
			seconds = seconds + 0.6,
			cues = {},
			streams = {},
			step = function(t: number)
				ring(t / seconds)
				if not options.low then
					deep((t - 0.12) / seconds)
				end
			end,
		}
	end
end
