--!strict
-- AuraGame: the aura as the game draws it today (Controllers/Effects/Auras), out of its own modules and
-- numbers, to put beside any other.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Effects = ReplicatedStorage.Client.Controllers.Effects
local Ribbons = require(Effects.Ribbons)
local Specks = require(Effects.Specks)
local WonderLooks = require(ReplicatedStorage.Shared.Config.WonderLooks)
local Kit = require(script.Parent.Parent.Kit)

-- With `isOld`, with the textures of Roblox it had before those of our own.
return function(name: string, isOld: boolean?): Kit.Builder
	return function(folder: Folder, options: Kit.Options): Kit.Look
		local look = WonderLooks.Auras[name]
		local stack = Ribbons.build("Aura", look.Pillar.Ribbons, "pillar")
		stack.spot.Size = Vector3.new(4, 3, 4) * 1.4
		stack.spot.Parent = folder
		local streams: { Kit.Stream } = {}
		if not options.low then
			local rows = {}
			for index, row in look.Specks do
				local copy = table.clone(row) :: any
				copy.Sheet = if isOld then nil else row.Sheet
				rows[index] = copy
			end
			for index, emitter in Specks.fill(stack.spot, rows) do
				table.insert(
					streams,
					{ from = 0, to = 1e6, rate = look.Specks[index].Rate, emitter = emitter }
				)
			end
		end
		local at = options.at.Position + Vector3.new(0, 1.8, 0)
		return {
			lead = 0,
			seconds = 6,
			cues = {},
			streams = streams,
			step = function()
				-- None shows in `Low`.
				local width = if options.low then 0 else 1
				local top = at + Vector3.yAxis * look.Pillar.Height
				Ribbons.draw(stack, at, top, width, "High")
			end,
		}
	end
end
