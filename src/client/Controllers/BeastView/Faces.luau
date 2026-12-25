--!strict
-- Faces: what moves of the face of a beast that sleeps badly, over a drawing that has no clip for it: an eye
-- that opens, the ears and the head (spec 007, A1). A creature sleeps in one piece: it has only the eye. The
-- parts of blocks keep their place from the drawing, whoever moves that. Only Unrest uses it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Tantrums)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local CreatureTemplates = require(script.Parent.CreatureTemplates)
local OnePiece = require(script.Parent.OnePiece)

-- A part of a drawing and its place from the pivot, at scale 1.
type Piece = { read part: BasePart, read rest: CFrame }

export type Face = {
	read drawing: Model,
	-- The body it sleeps in, for a creature: its eye is on it and shows only with it.
	read lying: BasePart?,
	-- One ear, whole, and where it grows from: two at once look like a nod.
	read ear: { Piece },
	read root: Vector3,
	read head: { Piece },
	-- Where the head turns, from the pivot.
	read neck: Vector3,
	read eye: BasePart,
	-- Where the eye is and how big, wide open.
	read eyeAt: CFrame,
	read eyeSize: Vector3,
	-- What it shows now, not to write it again.
	open: number,
	flick: number,
	turn: number,
}

local LYING, EYE = "SleepBody", "OpenEye"
-- The parts of a drawing of blocks that are no block of it.
local OTHERS: { [string]: boolean } = { [EYE] = true, [OnePiece.Hub] = true, Bubble = true }
table.freeze(OTHERS)
local LOOK = Config.Unrest
-- What an eye of blocks is shut with, and how many times as tall as it the open one is.
local SHUT, OPENED = "EyeShut", 3
-- How far an eye is out of what it is on, and how far behind the head a part of it may start.
local PROUD, SLACK = 0.06, 0.4
-- An eye on the front of a head without lids: its place, as shares of half of it.
local FRONT = Vector3.new(0.5, 0.3, -1)

local Faces = {}

-- The face of each drawing that has shown one, or false for one that has none.
local faces: { [Model]: Face | false } = {}

local function eyePart(drawing: Model): BasePart
	local before = drawing:FindFirstChild(EYE)
	if before and before:IsA("BasePart") then
		return before
	end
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
		if part:IsA("BasePart") and part ~= drawing.PrimaryPart and not OTHERS[part.Name] then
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

-- The ear of `pieces` that moves, with its tip, and where it grows from: the bottom of its lowest part.
local function earOf(pieces: { Piece }, scale: number): ({ Piece }, Vector3)
	local ear: { Piece } = {}
	local lowest: Piece? = nil
	local side: number? = nil
	for _, piece in pieces do
		if string.find(piece.part.Name, "Ear") then
			side = side or math.sign(piece.rest.X)
			if math.sign(piece.rest.X) == side then
				table.insert(ear, piece)
				if lowest == nil or piece.rest.Y < lowest.rest.Y then
					lowest = piece
				end
			end
		end
	end
	local root = if lowest
		then lowest.rest * Vector3.new(0, -lowest.part.Size.Y / scale / 2, 0)
		else Vector3.zero
	return ear, root
end

-- The face of a creature that lies as `lying`; `data` is how it sleeps.
local function faceOfCreature(
	drawing: Model,
	lying: BasePart,
	species: string?,
	data: Creature.Asleep
): Face
	local eyeAt, eyeSize = eyeOfCreature(data, species or "")
	return {
		drawing = drawing,
		lying = lying,
		ear = {},
		root = Vector3.zero,
		head = {},
		neck = Vector3.zero,
		eye = eyePart(drawing),
		eyeAt = eyeAt,
		eyeSize = eyeSize,
		open = 0,
		flick = 0,
		turn = 0,
	}
end

local function faceOfBlocks(drawing: Model): Face?
	local pieces, scale = piecesOf(drawing), drawing:GetScale()
	local head = headOf(pieces)
	if head == nil then
		return nil
	end
	local back = head.rest.Z + head.part.Size.Z / scale / 2
	local front: { Piece } = {}
	for _, piece in pieces do
		local reach = piece.part.Size.Z / scale / 2
		if piece == head or piece.rest.Z + reach <= back + SLACK then
			table.insert(front, piece)
		end
	end
	local ear, root = earOf(pieces, scale)
	local eyeAt, eyeSize = eyeOfBlocks(pieces, head, scale)
	return {
		drawing = drawing,
		lying = nil,
		ear = ear,
		root = root,
		head = front,
		neck = Vector3.new(head.rest.X, head.rest.Y, back),
		eye = eyePart(drawing),
		eyeAt = eyeAt,
		eyeSize = eyeSize,
		open = 0,
		flick = 0,
		turn = 0,
	}
end

-- The face of `drawing`, of a beast of `species`, always the same one; `data` is how its creature sleeps. The
-- first time, the drawing is at rest. nil for one without a head.
function Faces.of(drawing: Model, species: string?, data: Creature.Asleep?): Face?
	local known = faces[drawing]
	-- A drawing that changes into its mutation has another body.
	if known == false then
		return nil
	elseif known and (known.lying == nil or known.lying.Parent == drawing) then
		return known
	elseif known == nil then
		drawing.Destroying:Once(function()
			faces[drawing] = nil
		end)
	end
	local found = drawing:FindFirstChild(LYING)
	local face: Face? = nil
	if found and found:IsA("BasePart") then
		-- One with a face of its own has its eyes there (Expressions).
		local hasOwn = species ~= nil and CreatureTemplates.faceOf(species) ~= nil
		face = if data and not hasOwn then faceOfCreature(drawing, found, species, data) else nil
	else
		face = faceOfBlocks(drawing)
	end
	faces[drawing] = face or false
	return face
end

-- Whether the eye of `face` may show: that of a creature, while the body it is on does.
local function hasEye(face: Face): boolean
	return face.lying == nil or face.lying.Transparency < 1
end

-- Shows `face` with its eye `open`, from 0 to 1, an ear turned by `flick` and the head by `turn`, in
-- degrees. A face at rest costs nothing.
function Faces.show(face: Face, open: number, flick: number, turn: number)
	local drawing = face.drawing
	local seen = if hasEye(face) then open else 0
	local hasTurned = turn ~= face.turn
	local isStill = not hasTurned and flick == face.flick
	if isStill and seen == face.open and (seen == 0 or face.lying == nil) then
		return
	end
	local scale = drawing:GetScale()
	local neck = CFrame.new(face.neck * scale)
	local turned = neck * CFrame.Angles(0, math.rad(turn), 0) * neck:Inverse()
	if hasTurned then
		for _, piece in face.head do
			local rest = piece.rest.Rotation + piece.rest.Position * scale
			OnePiece.put(drawing, piece.part, turned * rest)
		end
	end
	if not isStill then
		local root = CFrame.new(face.root * scale)
		local flicked = turned * root * CFrame.Angles(0, 0, math.rad(flick)) * root:Inverse()
		for _, piece in face.ear do
			local rest = piece.rest.Rotation + piece.rest.Position * scale
			OnePiece.put(drawing, piece.part, flicked * rest)
		end
	end
	local eye = face.eye
	eye.Transparency = if seen > 0 then 0 else 1
	if seen > 0 then
		local size, at = face.eyeSize * scale, face.eyeAt.Rotation + face.eyeAt.Position * scale
		eye.Size = Vector3.new(size.X, size.Y * seen, size.Z)
		if face.lying then
			eye.CFrame = face.lying.CFrame * at
		else
			OnePiece.put(drawing, eye, turned * at)
		end
	end
	face.open, face.flick, face.turn = seen, flick, turn
end

-- Opens the eyes of `drawing`, of a beast that is up, for as long as it is drawn: its lids become its eyes, and
-- one of blocks without lids gets an eye. A creature with a model has its own.
function Faces.wake(drawing: Model)
	local hasLids = false
	for _, part in drawing:GetChildren() do
		if part:IsA("BasePart") and string.find(part.Name, SHUT) then
			hasLids = true
			part.Size *= Vector3.new(1, OPENED, 1)
			part.Color = LOOK.EyeColor
			part.Material = Enum.Material.Neon
		end
	end
	local body = drawing.PrimaryPart
	-- What a creature turns around is never seen.
	local isOfBlocks = body ~= nil and body.Transparency < 1
	local face = if isOfBlocks and not hasLids then Faces.of(drawing) else nil
	if face then
		Faces.show(face, 1, 0, 0)
	end
end

return Faces
