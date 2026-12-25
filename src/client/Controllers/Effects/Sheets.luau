--!strict
-- Sheets: has an emitter play the frames of a picture of our own (Config/ParticleSheets).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ParticleSheets = require(ReplicatedStorage.Shared.Config.ParticleSheets)

local ALL = { ParticleSheets.Star, ParticleSheets.Shard, ParticleSheets.Smoke, ParticleSheets.Ring }

local Sheets = {}

-- The ones whose picture is here.
local here: { [ParticleSheets.Sheet]: boolean } = {}

-- Brings the picture of every sheet with `preload`, which yields, so that none is late the first time.
function Sheets.bring(preload: (ids: { string }) -> boolean)
	for _, sheet in ALL do
		local texture = sheet.Texture
		if texture then
			task.spawn(function()
				local isDone, came = pcall(preload, { texture })
				here[sheet] = isDone and came
			end)
		end
	end
end

-- Whether the picture of `sheet` is here, for what has something else to show without it.
function Sheets.isHere(sheet: ParticleSheets.Sheet): boolean
	return here[sheet] == true
end

-- Dresses `emitter`, which has a texture of Roblox, with `sheet`. Without one, or with one that is not
-- uploaded, it stays as it is: a grid on another texture would show a sixteenth of it.
function Sheets.wear(emitter: ParticleEmitter, sheet: ParticleSheets.Sheet?)
	local texture = if sheet then sheet.Texture else nil
	if sheet == nil or texture == nil then
		return
	end
	emitter.Texture = texture
	emitter.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
	emitter.FlipbookMode = sheet.Mode
	emitter.FlipbookFramerate = sheet.PerSecond
	emitter.FlipbookStartRandom = sheet.StartsAnywhere
	emitter.Rotation = sheet.Rotation
	emitter.RotSpeed = sheet.Spin
end

return Sheets
