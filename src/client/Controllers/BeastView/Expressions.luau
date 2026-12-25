--!strict
-- Expressions: the faces of the creatures that are near the camera (spec 008, T11): blocks welded over the piece
-- each eye is on, or over the sleeping body, so that they go with it and cost nothing while the face stays. How
-- they look is Rules/ExpressionRules and where each eye is, Config/Faces. CreatureDrawings says every frame
-- which drawings have one; whoever knows what a beast feels says it with `want`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Expressions)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local ExpressionRules = require(ReplicatedStorage.Shared.Rules.ExpressionRules)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local CreatureLevels = require(script.Parent.CreatureLevels)
local CreaturePose = require(script.Parent.CreaturePose)
local CreatureTemplates = require(script.Parent.CreatureTemplates)

-- What this reads of a drawing (CreatureAssembly.Drawing).
type Drawn = {
	read model: Model,
	read distance: number,
	read creature: Creature.Creature,
	read pieces: { [string]: BasePart },
	read asleep: BasePart?,
	read clip: string,
	read scale: number,
	shownNear: boolean?,
}

-- One block of a face and what it is welded with.
type Fixed = { read part: BasePart, read joint: Weld }
-- An eye with its blocks, and whether it is the one that opens asleep.
type Eye = {
	read data: Creature.Eye,
	read blocks: { [ExpressionRules.Part]: Fixed },
	read isTop: boolean,
}

type Face = {
	read drawing: Drawn,
	read folder: Folder,
	read colors: Creature.Tint,
	read eyes: { Eye },
	-- The eyes it is made with.
	read covered: { BasePart },
	-- What it shows, what it showed before and the seconds left to get there.
	name: Config.Name,
	before: Config.Name,
	left: number,
	-- What it was last written with.
	lies: boolean,
	scale: number,
	isLow: boolean,
}

local FOLDER, EYES = "Face", "^Eyes"
local PARTS: { ExpressionRules.Part } = { "Globe", "Pupil", "Lid", "Low", "Brow" }
table.freeze(PARTS)
-- A wedge is as tall as its box at its back and nothing at its front: its back goes to the snout.
local WEDGE = CFrame.fromMatrix(Vector3.zero, -Vector3.zAxis, Vector3.yAxis)

local Expressions = {}

local faces: { [Model]: Face } = {}
local wanted: { [Model]: Config.Name } = setmetatable({}, { __mode = "k" }) :: any

local function newBlock(name: ExpressionRules.Part, folder: Folder): Fixed
	local part = Instance.new("Part")
	CreatureTemplates.seenOnly(part, name)
	part.Material = CreatureView.Material
	part.Massless = true
	part.Anchored = false
	if name == "Brow" then
		part.Shape = Enum.PartType.Wedge
	elseif name == "Globe" or name == "Pupil" then
		local round = Instance.new("SpecialMesh")
		round.MeshType = Enum.MeshType.Sphere
		round.Parent = part
	end
	local joint = Instance.new("Weld")
	joint.Part1 = part
	joint.Parent = part
	part.Parent = folder
	return { part = part, joint = joint }
end

-- The eye that is most up of those that show asleep: it is the one that opens.
local function topOf(eyes: { Creature.Eye }): Creature.Eye?
	local top: Creature.Eye?, high = nil, -math.huge
	for _, eye in eyes do
		if eye.Lying and eye.Lying.Out.Y > high then
			top, high = eye, eye.Lying.Out.Y
		end
	end
	return top
end

-- A new face for `drawing`, with none of its blocks written yet, that nobody owns.
local function assemble(drawing: Drawn, data: Creature.Face, name: Config.Name): Face
	local folder, top = Instance.new("Folder"), topOf(data.Eyes)
	folder.Name = FOLDER
	local eyes: { Eye } = {}
	for _, eye in data.Eyes do
		local blocks = {}
		for _, part in PARTS do
			blocks[part] = newBlock(part, folder)
		end
		table.insert(eyes, { data = eye, blocks = blocks, isTop = eye == top })
	end
	local covered: { BasePart } = {}
	for piece, part in drawing.pieces do
		if string.find(piece, EYES) then
			table.insert(covered, part)
		end
	end
	return {
		drawing = drawing,
		folder = folder,
		colors = data.Tints[drawing.creature.Mutation or ""] or data.Tint,
		eyes = eyes,
		covered = covered,
		name = name,
		before = name,
		left = 0,
		lies = false,
		-- No drawing has it: the first time it is written.
		scale = 0,
		isLow = false,
	}
end

local function build(model: Model, drawing: Drawn, data: Creature.Face, name: Config.Name): Face
	local face = assemble(drawing, data, name)
	faces[model] = face
	model.Destroying:Once(function()
		faces[model] = nil
	end)
	return face
end

-- The part an eye is on now, and its frame from the middle of that part: along the skin to the snout, up along
-- it, and out or in. The first number is 1 when that frame looks out of the skin, and -1 when it looks into it;
-- the second, how much further out the brow goes. nil for an eye that does not show.
local function frameOf(
	drawing: Drawn,
	eye: Creature.Eye,
	lies: boolean
): (BasePart?, CFrame, number, number?)
	local seat = if lies then eye.Lying else eye.Seat
	local base = if lies then drawing.asleep else drawing.pieces[eye.Piece]
	if seat == nil or base == nil then
		-- Its blocks still hang from something: what is not anchored nor welded falls out of the world.
		return base or drawing.model.PrimaryPart, CFrame.identity, 1, nil
	end
	local middle = Vector3.zero
	if lies then
		middle = if drawing.creature.Asleep then drawing.creature.Asleep.Offset else middle
	else
		for _, piece in drawing.creature.Pieces do
			middle = if piece.Name == eye.Piece then piece.Offset else middle
		end
	end
	local up = seat.Out:Cross(seat.Side)
	-- Asleep the head may be on its side: up is what is over the eye when it is awake.
	local flips = eye.Seat.Out:Cross(eye.Seat.Side).Y < 0
	up = if flips then -up else up
	local frame = CFrame.fromMatrix((seat.At - middle) * drawing.scale, seat.Side, up)
	return base,
		frame,
		if frame.ZVector:Dot(seat.Out) >= 0 then 1 else -1,
		seat.Brow * drawing.scale
end

local function colorOf(face: Face, name: ExpressionRules.Part, isOpen: boolean): Color3
	if name == "Brow" then
		return face.colors.Brow
	elseif name == "Globe" then
		return if isOpen then face.colors.Glow else face.colors.Lid
	elseif name == "Pupil" or not isOpen then
		return Config.Ink
	end
	return face.colors.Lid
end

-- Writes `eye` of `face` with `look`.
local function write(face: Face, eye: Eye, look: Config.Look)
	local base, frame, outward, brow = frameOf(face.drawing, eye.data, face.lies)
	local blocks = if brow
		then ExpressionRules.blocks(look, eye.data.Half * face.drawing.scale)
		else {}
	for name, fixed in eye.blocks do
		local block, part = blocks[name], fixed.part
		fixed.joint.Part0 = base
		part.Transparency = if block then 0 else 1
		if block == nil then
			continue
		end
		local out = block.At.Z + (if name == "Brow" and brow then brow else 0)
		local at = Vector3.new(block.At.X, block.At.Y, out * outward)
		local place = CFrame.new(at) * CFrame.Angles(0, 0, -math.rad(block.Turn))
		local size = block.Half * 2
		if name == "Brow" then
			place *= WEDGE
			size = Vector3.new(size.Z, size.Y, size.X)
		end
		part.Size = size
		part.Color = colorOf(face, name, look.Open)
		if name == "Globe" then
			local glows = look.Open and not face.isLow
			part.Material = if glows then Enum.Material.Neon else CreatureView.Material
			if glows then
				part.Color = Color3.new():Lerp(part.Color, Config.GlowLevel)
			end
		end
		fixed.joint.C0 = frame * place
	end
end

-- Hides the eyes a creature is made with: those of the face go over them.
local function coverEyes(face: Face)
	for _, piece in face.covered do
		if piece.Transparency < 1 then
			piece.Transparency = 1
		end
	end
end

-- Has the drawing `model` show `name` when it goes with how it is, or its plain face with nil.
function Expressions.want(model: Model, name: Config.Name?)
	wanted[model] = name
end

-- Takes the face off `model`, if it has one.
function Expressions.hide(model: Model)
	local face = faces[model]
	if face then
		faces[model] = nil
		face.folder:Destroy()
		-- What shows of it is written again, with its own eyes.
		face.drawing.shownNear = nil
	end
end

-- Shows the face of `drawing`, that of `model`, `seconds` after the last time. It is called with what shows of
-- it already right, and writes only what changes.
local function show(drawing: Drawn, seconds: number)
	local model = drawing.model
	local data = CreatureTemplates.faceOf(drawing.creature.Id)
	if data == nil then
		return
	end
	local lies = CreaturePose.lying(drawing.creature, drawing.clip) ~= nil
	local name = ExpressionRules.of(lies, wanted[model])
	local face = faces[model]
	if face and face.drawing ~= drawing then
		-- It changed into its mutation: its parts are others.
		face.folder:Destroy()
		face = nil
	end
	local shown = face or build(model, drawing, data, name)
	if name ~= shown.name then
		shown.before, shown.name, shown.left = shown.name, name, Config.BlendSeconds
	end
	local isLow = CreatureLevels.isLow()
	local isSame = shown.lies == lies and shown.scale == drawing.scale and shown.isLow == isLow
	if not lies then
		coverEyes(shown)
	end
	if isSame and shown.left <= 0 then
		return
	end
	shown.left = math.max(shown.left - seconds, 0)
	shown.lies, shown.scale, shown.isLow = lies, drawing.scale, isLow
	local before, now = Config.Looks[shown.before], Config.Looks[shown.name]
	local look = ExpressionRules.between(before, now, 1 - shown.left / Config.BlendSeconds)
	for _, eye in shown.eyes do
		-- Asleep only one opens.
		write(shown, eye, if lies and not eye.isTop then Config.Looks.Asleep else look)
	end
	if shown.folder.Parent == nil then
		shown.folder.Parent = model
	end
end

-- The still drawings that wait for their face: one is put a frame, so that a window full of them opens in time.
-- Each says whether it put one.
local queue: { () -> boolean } = {}
local isPutting = false

local function putNext(put: () -> boolean)
	table.insert(queue, put)
	if isPutting then
		return
	end
	isPutting = true
	task.spawn(function()
		while #queue > 0 do
			local isDone, answer: any = pcall(table.remove(queue, 1) :: () -> boolean)
			if not isDone then
				CreatureTemplates.warn(`Expressions: a still drawing has no face: {answer}`)
			elseif answer then
				task.wait()
			end
		end
		isPutting = false
	end)
end

-- Puts the shut eyes of `data` on `body`, the sleeping body of `model`. They are left where they go, like the
-- rest of a still drawing: in a ViewportFrame no weld would hold them.
local function putShut(
	model: Model,
	creature: Creature.Creature,
	body: BasePart,
	data: Creature.Face
)
	local face = assemble({
		model = model,
		distance = 0,
		creature = creature,
		pieces = {},
		asleep = body,
		clip = "Sleep",
		scale = model:GetScale(),
	}, data, "Asleep")
	face.lies = true
	for _, eye in face.eyes do
		write(face, eye, Config.Looks.Asleep)
		for _, fixed in eye.blocks do
			local part, place = fixed.part, body.CFrame * fixed.joint.C0
			fixed.joint:Destroy()
			if part.Transparency < 1 then
				part.Anchored = true
				part.CFrame = place
			else
				part:Destroy()
			end
		end
	end
	face.folder.Parent = model
end

-- Shuts, once and for all, the eyes of `model`: a still drawing of `creature` that is its sleeping `body`, for
-- a card or a film. A mesh may take seconds to come, and a moment to be seen the first time, and nothing of
-- a face does, so the face waits for it: eyes would float alone meanwhile.
function Expressions.shut(model: Model, creature: Creature.Creature, body: BasePart)
	-- That of the body it had before its mutation came.
	local old = model:FindFirstChild(FOLDER)
	if old then
		old:Destroy()
	end
	local data = CreatureTemplates.faceOf(creature.Id)
	if data == nil or topOf(data.Eyes) == nil then
		return
	end
	CreatureTemplates.whenSeen(body, function()
		putNext(function()
			-- It may be gone by now, or have changed into its mutation, with a body that waits for its own.
			local isThere = body.Parent == model
			if isThere then
				putShut(model, creature, body, data)
			end
			return isThere
		end)
	end)
end

local function isNearer(a: Drawn, b: Drawn): boolean
	return a.distance < b.distance
end

-- Shows the faces of the nearest of `nearby`, the near drawings of a frame, `seconds` after the last one, and
-- takes them off the others. It may leave `nearby` in another order.
function Expressions.step<T>(nearby: { T & Drawn }, seconds: number)
	local most = if CreatureLevels.isLow() then Config.LowMaxShown else Config.MaxShown
	if #nearby > most then
		table.sort(nearby, isNearer)
	end
	local isMade = false
	for place, drawing in nearby do
		-- One that has it keeps it a little longer: at the limit it would come and go.
		local margin = if faces[drawing.model] then 1 else 0
		local isIn = place <= most + margin * Config.MarginShown
		if not isIn or drawing.distance > Config.Studs + margin * Config.MarginStuds then
			Expressions.hide(drawing.model)
		elseif margin > 0 then
			show(drawing, seconds)
		elseif not isMade then
			-- Twelve new ones in a frame are a jolt of 10 ms (measured): one is made a frame.
			show(drawing, seconds)
			isMade = faces[drawing.model] ~= nil
		end
	end
end

return Expressions
