--!strict
-- BeastBlocks: builds the local drawing of a beast, a few blocks in its look, and the Zzz that
-- floats over it while it sleeps. Only the client sees what this builds. BeastView owns it and
-- hands drawings to Carry through `ctx`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)

local ZZZ_TEXT = "Zzz"

local BeastBlocks = {}

-- A block that is only seen: anchored and out of the way of physics, touches and raycasts.
local function block(spec: BeastLook.Block, parent: Model): BasePart
	local part = Instance.new("Part")
	part.Name = spec.Name
	part.Size = spec.Size
	part.Color = spec.Color
	part.Material = spec.Material or BeastLook.Material
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CFrame = CFrame.new(spec.Offset)
	part.Parent = parent
	return part
end

local function zzzOf(adornee: BasePart): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "Zzz"
	gui.Size = UDim2.fromScale(BeastLook.ZzzSize.X, BeastLook.ZzzSize.Y)
	gui.StudsOffset = Vector3.new(0, BeastLook.ZzzLift, 0)
	gui.Enabled = false
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Text = ZZZ_TEXT
	label.TextScaled = true
	label.FontFace = BeastLook.ZzzFont
	label.TextColor3 = BeastLook.ZzzColor
	local stroke = Instance.new("UIStroke")
	stroke.Color = BeastLook.ZzzStroke
	stroke.Thickness = BeastLook.ZzzStrokeThickness
	stroke.Parent = label
	label.Parent = gui
	gui.Adornee = adornee
	gui.Parent = adornee
	return gui
end

-- The blocks of `species`, or the default ones of Config/BeastLook for a species without a look.
local function blocksOf(species: string?): { BeastLook.Block }
	local look = if species then BeastLook.Species[species] else nil
	return if look then look.Blocks else BeastLook.Blocks
end

-- Builds the drawing of a beast of `species` named `name`, pivoted at the origin and without a
-- parent: the caller places it and owns it. Its Zzz starts hidden.
function BeastBlocks.build(name: string, species: string?): (Model, BillboardGui)
	local model = Instance.new("Model")
	model.Name = name
	local root: BasePart? = nil
	for _, spec in blocksOf(species) do
		local part = block(spec, model)
		root = root or part
	end
	local primary = assert(root, "BeastBlocks: Config/BeastLook has no blocks")
	model.PrimaryPart = primary
	return model, zzzOf(primary)
end

return BeastBlocks
