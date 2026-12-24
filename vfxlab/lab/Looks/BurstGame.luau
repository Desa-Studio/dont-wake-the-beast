--!strict
-- BurstGame: the burst of a mutation as the game has it (Config/EffectLooks), out of its own numbers and
-- modules: as it is, or `isOld`, with the textures of Roblox it had before those of our own.
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Effects = ReplicatedStorage.Client.Controllers.Effects
local Figures = require(Effects.Figures)
local Sheets = require(Effects.Sheets)
local EffectLooks = require(ReplicatedStorage.Shared.Config.EffectLooks)
local Kit = require(script.Parent.Parent.Kit)

-- As the client of the game does (Main).
Sheets.bring(function(ids: { string }): boolean
	local came = true
	local wearer = Instance.new("Decal")
	wearer.Texture = ids[1]
	ContentProvider:PreloadAsync({ wearer }, function(_id: string, status: Enum.AssetFetchStatus)
		came = status == Enum.AssetFetchStatus.Success
	end)
	return came
end)

return function(mutation: string, isOld: boolean): Kit.Builder
	return function(folder: Folder, options: Kit.Options): Kit.Look
		local look = EffectLooks.Bursts[`{mutation}Burst`]
		local spot = Kit.host(folder, options.at + Vector3.new(0, 1, 0), look.Area)
		local cues: { Kit.Cue } = {}
		for _, row in look.Particles do
			local emitter = Kit.emitter(spot, row.Texture, {
				Color = row.Color,
				Lifetime = row.Lifetime,
				Size = row.Size,
				Transparency = row.Transparency or NumberSequence.new(0),
				Speed = row.Speed,
				SpreadAngle = Vector2.new(row.Spread, row.Spread),
				Acceleration = row.Acceleration or Vector3.zero,
				Drag = row.Drag or 0,
				RotSpeed = row.Spin or NumberRange.new(0),
				Rotation = NumberRange.new(0, 360),
				LightEmission = row.LightEmission,
				LightInfluence = row.LightInfluence,
				EmissionDirection = Enum.NormalId.Top,
			})
			if not isOld then
				Sheets.wear(emitter, row.Sheet)
			end
			table.insert(cues, { at = 0, emitter = emitter, count = row.Burst })
		end
		local wave = Figures.build("Wave")
		wave.setDetail(if options.low then "Low" else "High")
		local hasStarted = false
		return {
			lead = 0.1,
			seconds = 3,
			cues = if options.low then {} else cues,
			streams = {},
			step = function(t: number)
				if t < 0 then
					return
				end
				if not hasStarted then
					hasStarted = true
					-- Without how long it lasts, the wave is of plain arcs, as it was.
					wave.start(spot, {
						size = look.WaveStuds,
						color = look.WaveColor,
						seconds = if isOld then nil else look.Seconds,
					})
				end
				wave.step(math.min(t / look.Seconds, 1), spot.CFrame, Vector3.zero)
			end,
		}
	end
end
