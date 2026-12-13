--!strict
-- BeastBlocks: builds the local drawing of a beast, a few blocks in its look, and the Zzz that
-- floats over it while it sleeps. Only the client sees what this builds. BeastView owns it and
-- hands drawings to Carry through `ctx`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)

local ZZZ_TEXT = "Zzz"

local BeastBlocks = {}

local BAND_NAME = "MutationBand"

-- A block that is only seen: anchored and out of the way of physics, touches and raycasts. Its
-- neon takes `accent` when one is given.
local function block(spec: BeastLook.Block, parent: Model, accent: Color3?): BasePart
	local material = spec.Material or BeastLook.Material
	local part = Instance.new("Part")
	part.Name = spec.Name
	part.Size = spec.Size
	part.Color = if accent and material == Enum.Material.Neon then accent else spec.Color
	part.Material = material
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

-- The neon band of a mutation round `body`, the first block of a look, at its middle.
local function bandOf(body: BeastLook.Block, accent: Color3): BeastLook.Block
	local band = BeastLook.MutationBand
	local grow = 2 * band.Thickness
	return {
		Name = BAND_NAME,
		Size = Vector3.new(body.Size.X + grow, body.Size.Y + grow, band.Width),
		Offset = body.Offset,
		Color = accent,
		Material = Enum.Material.Neon,
	}
end

-- Builds the drawing of a beast of `species` named `name`, pivoted at the origin and without a
-- parent: the caller places it and owns it. Its Zzz starts hidden. With a `mutation` of
-- Config/BeastLook its neon takes the mutation's accent and it wears the mutation's band.
function BeastBlocks.build(name: string, species: string?, mutation: string?): (Model, BillboardGui)
	local model = Instance.new("Model")
	model.Name = name
	local mutationLook = if mutation then BeastLook.Mutations[mutation] else nil
	local accent = if mutationLook then mutationLook.Accent else nil
	local blocks = blocksOf(species)
	local root: BasePart? = nil
	for _, spec in blocks do
		local part = block(spec, model, accent)
		root = root or part
	end
	if accent and blocks[1] then
		block(bandOf(blocks[1], accent), model, accent)
	end
	local primary = assert(root, "BeastBlocks: Config/BeastLook has no blocks")
	model.PrimaryPart = primary
	return model, zzzOf(primary)
end

return BeastBlocks
