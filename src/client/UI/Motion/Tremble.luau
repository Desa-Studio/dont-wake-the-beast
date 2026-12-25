--!strict
-- Tremble: how the pieces of the interface that are in danger shake (Theme.Guide.Tremble): the bar of a restless
-- beast, that of a cage about to break and the mark of a beast that heard the player. Who shakes keeps the
-- phase, and writes the turn in what it shakes. For who asked Roblox for less motion nothing does.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
local Theme = require(script.Parent.Parent.Theme)

local LOOK = Theme.Guide.Tremble

local Tremble = {}

-- The phase `seconds` after `phase`, in radians.
function Tremble.pass(phase: number, seconds: number): number
	return (phase + LOOK.Speed * seconds) % (2 * math.pi)
end

-- How far a piece turns at `phase`, in degrees: up to `most`, or as a restless beast. Each `index` is out of
-- step with the one before.
function Tremble.turn(phase: number, index: number, most: number?): number
	return if CameraShot.isStill() then 0 else (most or LOOK.Turn) * math.sin(phase + index)
end

return Tremble
