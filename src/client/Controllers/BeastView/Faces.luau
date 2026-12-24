--!strict
-- Faces: what moves of the face of a beast that sleeps badly, over a drawing that has no clip for it: an eye
-- that opens, the ears and the head (spec 007, A1). A creature sleeps in one piece: it has only the eye. The
-- parts of blocks keep their place from the drawing, whoever moves that. Only Unrest uses it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Tantrums)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local CreatureTemplates = require(script.Parent.CreatureTemplates)

-- A part of a drawing and its place from the pivot, at scale 1.
type Piece = { read part: BasePart, read rest: CFrame }

export type Face = {
	read drawing: Model,
	-- The body it sleeps in, for a creature: its eye is on it and shows only with it.
	read lying: BasePart?,
	read ears: { Piece },
	read head: { Piece },
	-- Where the head turns, from the pivot.
	read neck: Vector3,
	read eye: BasePart,
	-- Where the eye is and how big, wide open.
	read eyeAt: CFrame,
	read eyeSize: Vector3,
	-- What it shows now, not to write it again.
	open: number,
	ear: number,
	turn: number,
}

local LYING, EYE = "SleepBody", "OpenEye"
local LOOK = Config.Unrest
-- What an eye of blocks is shut with, and how many times as tall as it the open one is.
local SHUT, OPENED = "EyeShut", 3
-- How far an eye is out of what it is on, and how far behind the head a part of it may start.
local PROUD, SLACK = 0.03, 0.4
-- An eye on the front of a head without lids: its place, as shares of half of it.
local FRONT = Vector3.new(0.5, 0.3, -1)

local Faces = {}

local function eyePart(drawing: Model): BasePart
	local eye = Instance.new("Part")
	CreatureTemplates.seenOnly(eye, EYE)
	eye.Material = Enum.Material.Neon
	eye.Color = LOOK.EyeColor
	eye.Size = LOOK.EyeSize
	eye.Transparency = 1
	eye.CFrame = drawing:GetPivot()
	eye.Parent = drawing
	return eye
end

-- The parts of `drawing` with their places at scale 1.
local function piecesOf(drawing: Model): { Piece }
	local pivot, scale = drawing:GetPivot(), drawing:GetScale()
	local pieces: { Piece } = {}
	for _, part in drawing:GetChildren() do
		if part:IsA("BasePart") and part ~= drawing.PrimaryPart and part.Name ~= EYE then
			local at = pivot:ToObjectSpace(part.CFrame)
			table.insert(pieces, { part = part, rest = at.Rotation + at.Position / scale })
		end
	end
	return pieces
end

-- The head of a drawing of blocks: the part of that name or, without one, the one farthest ahead.
local function headOf(pieces: { Piece }): Piece?
	local first: Piece? = nil
	for _, piece in pieces do
		if piece.part.Name == "Head" then
			return piece
		elseif first == nil or piece.rest.Z < first.rest.Z then
			first = piece
		end
	end
	return first
end

-- The eye of a creature with `data`, over the middle of the body it sleeps in.
local function eyeOfCreature(data: Creature.Asleep, species: string): (CFrame, Vector3)
	local eye = Config.Eyes[species]
	if eye == nil then
		-- Nobody has worked it out for this one: over its snout.
		local at = data.Snout - data.Offset + Vector3.new(0, 0.5, 0)
		return CFrame.new(at), LOOK.EyeSize
	end
	local out = eye.Out.Unit
	local up = out:Cross(eye.Ahead).Unit
	local at = eye.At - data.Offset + out * PROUD
	return CFrame.fromMatrix(at, up:Cross(out), up, out), LOOK.EyeSize
end

-- The eye of a drawing of blocks whose head is `head`: over the lid that is up, or on the front.
local function eyeOfBlocks(pieces: { Piece }, head: Piece, scale: number): (CFrame, Vector3)
	for _, piece in pieces do
		if string.find(piece.part.Name, SHUT) and piece.rest.X >= 0 then
			local size = piece.part.Size / scale
			return piece.rest, Vector3.new(size.X + 2 * PROUD, size.Y * OPENED, size.Z + PROUD)
		end
	end
	local half = head.part.Size / scale / 2
	return head.rest * CFrame.new(half * FRONT - Vector3.new(0, 0, PROUD)), LOOK.EyeSize
end

-- The face of `drawing`, of a beast of `species`, which is at rest now; `data` is how its creature sleeps.
function Faces.of(drawing: Model, species: string?, data: Creature.Asleep?): Face?
	local found = drawing:FindFirstChild(LYING)
	local lying = if found and found:IsA("BasePart") then found else nil
	local ears: { Piece }, front: { Piece } = {}, {}
	local neck, eyeAt, eyeSize = Vector3.zero, CFrame.identity, LOOK.EyeSize
	if lying then
		if data == nil then
			return nil
		end
		eyeAt, eyeSize = eyeOfCreature(data, species or "")
	else
		local pieces, scale = piecesOf(drawing), drawing:GetScale()
		local head = headOf(pieces)
		if head == nil then
			return nil
		end
		local back = head.rest.Z + head.part.Size.Z / scale / 2
		neck = Vector3.new(head.rest.X, head.rest.Y, back)
		for _, piece in pieces do
			local reach = piece.part.Size.Z / scale / 2
			if piece == head or piece.rest.Z + reach <= back + SLACK then
				table.insert(front, piece)
			end
			if string.find(piece.part.Name, "Ear") then
				table.insert(ears, piece)
			end
		end
		eyeAt, eyeSize = eyeOfBlocks(pieces, head, scale)
	end
	return {
		drawing = drawing,
		lying = lying,
		ears = ears,
		head = front,
		neck = neck,
		eye = eyePart(drawing),
		eyeAt = eyeAt,
		eyeSize = eyeSize,
		open = 0,
		ear = 0,
		turn = 0,
	}
end

-- Whether the eye of `face` may show: that of a creature, while the body it is on does.
local function hasEye(face: Face): boolean
	return face.lying == nil or face.lying.Transparency < 1
end

-- Shows `face` with its eye `open`, from 0 to 1, an ear turned by `ear` and the head by `turn`, in
-- degrees. A face at rest costs nothing.
function Faces.show(face: Face, open: number, ear: number, turn: number)
	local drawing = face.drawing
	local seen = if hasEye(face) then open else 0
	local isStill = turn == face.turn and ear == face.ear
	if isStill and seen == face.open and (seen == 0 or face.lying == nil) then
		return
	end
	local scale, pivot = drawing:GetScale(), drawing:GetPivot()
	local neck = CFrame.new(face.neck * scale)
	local turned = neck * CFrame.Angles(0, math.rad(turn), 0) * neck:Inverse()
	if not isStill then
		for _, piece in face.head do
			piece.part.CFrame = pivot * turned * (piece.rest.Rotation + piece.rest.Position * scale)
		end
		for index, piece in face.ears do
			-- One ear only: two at once look like a nod.
			local flick = CFrame.Angles(0, 0, math.rad(if index == 1 then ear else 0))
			local at = piece.rest.Rotation + piece.rest.Position * scale
			local root = CFrame.new(0, -piece.part.Size.Y / 2, 0)
			piece.part.CFrame = pivot * turned * at * root * flick * root:Inverse()
		end
	end
	local eye = face.eye
	eye.Transparency = if seen > 0 then 0 else 1
	if seen > 0 then
		local size, at = face.eyeSize * scale, face.eyeAt.Rotation + face.eyeAt.Position * scale
		eye.Size = Vector3.new(size.X, size.Y * seen, size.Z)
		eye.CFrame = if face.lying then face.lying.CFrame * at else pivot * turned * at
	end
	face.open, face.ear, face.turn = seen, ear, turn
end

return Faces
