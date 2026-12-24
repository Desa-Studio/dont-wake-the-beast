--!strict
-- Drawing: one treadmill as this client draws it: from the template of its level, or from blocks while
-- there is none. It covers the server's body, which is only what holds the runner.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TreadmillModel = require(ReplicatedStorage.Shared.Types.TreadmillModel)
local Belt = require(script.Parent.Belt)
local Blocks = require(script.Parent.Blocks)
local PartMotion = require(script.Parent.PartMotion)
local Templates = require(script.Parent.Templates)

export type Drawing = {
	read instance: Model,
	read origin: CFrame,
	read level: number,
	-- The model it is drawn from; nil for one of blocks.
	read model: TreadmillModel.TreadmillModel?,
	read belt: Belt.Belt,
	-- The parts that move, in the order of `model.Moving`.
	read moving: { BasePart },
	-- Those of them that close its eyes.
	read lids: { BasePart },
	isAwake: boolean,
	-- The parts that throw a shadow, and whether they do now.
	read solids: { BasePart },
	hasShadow: boolean,
}

-- The parts to move this frame and where to, of every treadmill together.
export type Moves = { read parts: { BasePart }, read frames: { CFrame } }

-- What the parts over the open eyes of a beast are called in its model.
local LIDS = "Lids"

local Drawing = {}

-- The parts of `instance` that throw a shadow.
local function solidsOf(instance: Model): { BasePart }
	local solids: { BasePart } = {}
	for _, part in instance:GetChildren() do
		if part:IsA("BasePart") and part.CastShadow then
			table.insert(solids, part)
		end
	end
	return solids
end

-- Puts clones of the parts of `template` in `instance`, and returns those that move.
local function clonesOf(template: Templates.Template, origin: CFrame, instance: Model): { BasePart }
	for _, part in template.still do
		local copy = part:Clone()
		copy.CFrame = origin * part.CFrame
		copy.Parent = instance
	end
	local moving: { BasePart } = {}
	for at, part in template.moving do
		local copy = part:Clone()
		copy.CFrame = origin * PartMotion.at(template.model.Moving[at], 0)
		copy.Parent = instance
		moving[at] = copy
	end
	return moving
end

-- Builds the treadmill of `level` with the middle of its base at `origin`, named `name` and without a
-- parent. The caller owns it.
function Drawing.build(name: string, level: number, origin: CFrame): Drawing
	local instance = Instance.new("Model")
	instance.Name = name
	local template = Templates.of(level)
	local moving: { BasePart }, lids: { BasePart } = {}, {}
	local belt: Belt.Belt
	if template then
		moving = clonesOf(template, origin, instance)
		belt = Belt.ofModel(template.model.Belt, origin)
	else
		Blocks.build(level, origin, instance)
		belt = Belt.ofBlocks(origin, instance)
	end
	belt.part.Parent = instance
	for _, part in moving do
		if part.Name == LIDS then
			table.insert(lids, part)
		end
	end
	return {
		instance = instance,
		origin = origin,
		level = level,
		model = if template then template.model else nil,
		belt = belt,
		moving = moving,
		lids = lids,
		isAwake = false,
		solids = solidsOf(instance),
		hasShadow = true,
	}
end

-- Whether `drawing` still shows `level` as well as it can: a model that came replaces the blocks.
function Drawing.isCurrent(drawing: Drawing, level: number): boolean
	return drawing.level == level and (drawing.model ~= nil or Templates.of(level) == nil)
end

-- Opens the eyes of `drawing`, or closes them.
function Drawing.setAwake(drawing: Drawing, awake: boolean)
	if drawing.isAwake ~= awake then
		drawing.isAwake = awake
		for _, lid in drawing.lids do
			lid.Transparency = if awake then 1 else 0
		end
	end
end

-- Has `drawing` throw its shadow, or not: far away it is not worth what it costs.
function Drawing.setShadow(drawing: Drawing, on: boolean)
	if drawing.hasShadow ~= on then
		drawing.hasShadow = on
		for _, part in drawing.solids do
			part.CastShadow = on
		end
	end
end

-- Adds to `moves` where the parts of `drawing` are after `seconds`.
function Drawing.pose(drawing: Drawing, seconds: number, moves: Moves)
	local model = drawing.model
	if model == nil then
		return
	end
	for at, part in drawing.moving do
		table.insert(moves.parts, part)
		table.insert(moves.frames, drawing.origin * PartMotion.at(model.Moving[at], seconds))
	end
end

return Drawing
