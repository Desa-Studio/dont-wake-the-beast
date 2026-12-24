--!strict
-- Sheets: has an emitter play the frames of a sheet of our own (Config/ParticleSheets).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ParticleSheets = require(ReplicatedStorage.Shared.Config.ParticleSheets)

local Sheets = {}

-- Dresses `emitter`, which has a texture of Roblox, with `sheet`.
function Sheets.wear(_emitter: ParticleEmitter, _sheet: ParticleSheets.Sheet?) end

return Sheets
