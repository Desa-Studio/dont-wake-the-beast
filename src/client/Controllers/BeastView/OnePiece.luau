--!strict
-- OnePiece: a drawing of blocks that goes in one piece, for one that moves in every frame (Carry). What a
-- move costs goes by the parts that are written, so its blocks are welded to a hub nobody sees and two are:
-- the hub, and the body, which carries the pivot and breathes on its own (BlockSleeper). BeastBlocks joins
-- the drawings that ask for it and BeastView hands `place` to its peers. A creature is not welded, as its
-- clips move its pieces: of it, what shows is written.
local Workspace = game:GetService("Workspace")

local CreatureTemplates = require(script.Parent.CreatureTemplates)

type Whole = { read hub: BasePart, read body: BasePart, read joints: { [BasePart]: Weld } }

local BUBBLE = "Bubble"

local OnePiece = {}

-- The name of the hub, which is no block of a look.
OnePiece.Hub = "Hub"

local wholes: { [Model]: Whole } = {}
-- What moves in a call and where to: each call fills them again.
local parts: { BasePart }, places: { CFrame } = {}, {}

-- Welds `part` to the hub of `whole`, `at` from the pivot.
local function weld(whole: Whole, part: BasePart, at: CFrame)
	local joint = Instance.new("Weld")
	joint.Part0, joint.Part1 = whole.hub, part
	joint.C0 = at
	joint.Parent = part
	whole.joints[part] = joint
	part.Massless = true
	part.Anchored = false
end

-- Has the blocks of `drawing`, whose PrimaryPart is its body, go in one piece from now on.
function OnePiece.join(drawing: Model)
	local body = assert(drawing.PrimaryPart, "OnePiece: the drawing has no body")
	local pivot, hub = drawing:GetPivot(), Instance.new("Part")
	CreatureTemplates.seenOnly(hub, OnePiece.Hub)
	hub.Size = Vector3.one
	hub.Transparency = 1
	hub.CFrame = pivot
	local whole: Whole = { hub = hub, body = body, joints = {} }
	for _, part in drawing:GetChildren() do
		if part:IsA("BasePart") and part ~= body then
			weld(whole, part, pivot:ToObjectSpace(part.CFrame))
		end
	end
	hub.Parent = drawing
	wholes[drawing] = whole
	drawing.Destroying:Once(function()
		wholes[drawing] = nil
	end)
end

-- Puts `part` of `drawing`, in one piece or not, `at` from its pivot: a block, or one that came later.
function OnePiece.put(drawing: Model, part: BasePart, at: CFrame)
	local whole = wholes[drawing]
	if whole == nil or part == whole.body then
		part.CFrame = drawing:GetPivot() * at
		return
	end
	local joint = whole.joints[part]
	if joint then
		joint.C0 = at
	else
		weld(whole, part, at)
	end
end

local function send(part: BasePart, place: CFrame)
	table.insert(parts, part)
	table.insert(places, place)
end

-- Sends the root of the creature `drawing` to `pivot`, and what shows of it along. What does not show stays
-- behind: CreatureDrawings puts it in its place as it shows it.
local function sendCreature(drawing: Model, pivot: CFrame)
	local root, before = drawing.PrimaryPart, drawing:GetPivot()
	for _, part in drawing:GetChildren() do
		if part:IsA("BasePart") and part ~= root and part.Transparency < 1 then
			send(part, pivot * before:ToObjectSpace(part.CFrame))
		end
	end
	if root then
		send(root, pivot * root.PivotOffset:Inverse())
	end
end

-- Puts the pivot of each of `drawings` where `pivots` says, all in one call to the engine.
function OnePiece.place(drawings: { Model }, pivots: { CFrame })
	for index, drawing in drawings do
		local pivot, whole = pivots[index], wholes[drawing]
		if whole == nil then
			sendCreature(drawing, pivot)
			continue
		end
		-- Its snore is put over its snout frame by frame: until the next one, it goes along.
		local bubble = drawing:FindFirstChild(BUBBLE)
		if bubble and bubble:IsA("BasePart") and bubble.Transparency < 1 then
			send(bubble, pivot * whole.hub.CFrame:ToObjectSpace(bubble.CFrame))
		end
		send(whole.hub, pivot)
		send(whole.body, pivot * whole.body.PivotOffset:Inverse())
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(parts)
		table.clear(places)
	end
end

return OnePiece
