--!strict
-- BeastBlocks: builds the local drawing of a beast, a few blocks in its look, and the Zzz that
-- floats over it while it sleeps. Only the client sees what this builds. BeastView owns it and
-- hands drawings to Carry through `ctx`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local BlockParts = require(ReplicatedStorage.Shared.Infra.BlockParts)

local ZZZ_TEXT = "Zzz"

local BeastBlocks = {}

local BAND_NAME = "MutationBand"

-- The part of a block of a look in `parent`. Its neon takes `accent` when one is given.
local function block(spec: BeastLook.Block, parent: Model, accent: Color3?): BasePart
	local part = BlockParts.make(spec, BeastLook.Material)
	if accent and part.Material == Enum.Material.Neon then
		part.Color = accent
	end
	part.Parent = parent
	return part
end

-- The Zzz of the drawing whose first block is `adornee`, clear of the highest of its `blocks`.
local function zzzOf(adornee: BasePart, blocks: { BeastLook.Block }): BillboardGui
	local top = 0
	for _, spec in blocks do
		top = math.max(top, spec.Offset.Y + spec.Size.Y / 2)
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Zzz"
	gui.Size = UDim2.fromScale(BeastLook.ZzzSize.X, BeastLook.ZzzSize.Y)
	gui.StudsOffset = Vector3.new(0, math.max(BeastLook.ZzzLift, top + BeastLook.ZzzClear), 0)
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
	-- The pivot is the middle of the server's body, wherever the look puts its first block.
	primary.PivotOffset = primary.CFrame:Inverse()
	model.PrimaryPart = primary
	return model, zzzOf(primary, blocks)
end

return BeastBlocks
