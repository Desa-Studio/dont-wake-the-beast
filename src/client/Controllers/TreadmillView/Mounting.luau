--!strict
-- Mounting: how a new treadmill is put up when its owner rebirths: its body springs out of the ground, and
-- then each of its parts out of its place, one after the other. It moves nothing once it is over.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.TreadmillEffects)
local Drawing = require(script.Parent.Drawing)

type Drawing = Drawing.Drawing

-- A part as it ends up, from the middle of the base, and the point it grows from and since when.
type Piece = {
	read part: BasePart,
	read size: Vector3,
	read rest: CFrame,
	read from: Vector3,
	read delay: number,
}

export type Mounting = { read origin: CFrame, read pieces: { Piece }, elapsed: number }

-- How far over its size a part springs before it settles.
local OVERSHOOT = 1.7
-- What a part starts at: a part of no size cannot be.
local LEAST = 0.02

local Mounting = {}

-- From 0 to 1 with a spring over it at the end (the easing called "back out").
local function spring(share: number): number
	local left = math.clamp(share, 0, 1) - 1
	return 1 + (OVERSHOOT + 1) * left ^ 3 + OVERSHOOT * left ^ 2
end

-- Starts putting up `drawing`, which was just built, or goes on from `elapsed` with one that takes the
-- place of another.
function Mounting.start(drawing: Drawing, elapsed: number): Mounting
	local model = drawing.model
	local order: { [Instance]: number } = {}
	for at, part in drawing.moving do
		order[part] = at
	end
	local gap = (Config.MountSeconds - Config.GrowSeconds) / math.max(#drawing.moving, 1)
	local pieces: { Piece } = {}
	for _, part in drawing.instance:GetChildren() do
		if part:IsA("BasePart") then
			local at = order[part]
			table.insert(pieces, {
				part = part,
				size = part.Size,
				rest = drawing.origin:ToObjectSpace(part.CFrame),
				from = if at and model then model.Moving[at].Pivot else Vector3.zero,
				delay = if at then at * gap else 0,
			})
		end
	end
	local mounting: Mounting = { origin = drawing.origin, pieces = pieces, elapsed = elapsed }
	Mounting.step(mounting, 0)
	return mounting
end

-- Moves `mounting` on by `seconds`. Returns whether it is over: everything is then in its size and place.
function Mounting.step(mounting: Mounting, seconds: number): boolean
	mounting.elapsed += seconds
	local isOver = mounting.elapsed >= Config.MountSeconds
	for _, piece in mounting.pieces do
		local share = (mounting.elapsed - piece.delay) / Config.GrowSeconds
		local scale = if isOver then 1 else math.max(spring(share), LEAST)
		local rest = piece.rest
		piece.part.Size = piece.size * scale
		piece.part.CFrame = mounting.origin
			* CFrame.new(piece.from + (rest.Position - piece.from) * scale)
			* rest.Rotation
	end
	return isOver
end

return Mounting
