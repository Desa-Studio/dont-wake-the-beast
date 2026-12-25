--!strict
-- BeastBlocks: builds the local drawing of a beast out of a few blocks in its look. Only the client
-- sees what this builds. BeastView owns it and hands drawings to its peers through `ctx`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local BlockParts = require(ReplicatedStorage.Shared.Infra.BlockParts)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local BlockSleeper = require(script.Parent.BlockSleeper)
local CreatureLevels = require(script.Parent.CreatureLevels)
local OnePiece = require(script.Parent.OnePiece)

local BeastBlocks = {}

local BAND_NAME = "MutationBand"
-- The blocks a look may have its snout in, the best first.
local SNOUTS = { "Snout", "Beak", "Nose", "Mouth", "Head" }
table.freeze(SNOUTS)

-- The part of a block of a look in `parent`. Its neon takes `accent` when one is given.
local function block(spec: BeastLook.Block, parent: Model, accent: Color3?): BasePart
	local part = BlockParts.make(spec, BeastLook.Material)
	if accent and part.Material == Enum.Material.Neon then
		part.Color = accent
	end
	part.Parent = parent
	return part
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

-- Where the snore bubble of a look grows: the middle of the front of its snout, or of its body when
-- none of its `blocks` is one. A wedge comes down to its front, so there it is lower.
local function snoutOf(blocks: { BeastLook.Block }): Vector3
	local snout = blocks[1]
	for _, name in SNOUTS do
		for _, spec in blocks do
			if spec.Name == name then
				snout = spec
				break
			end
		end
		if snout.Name == name then
			break
		end
	end
	local size = snout.Size
	local down = if snout.Shape == Enum.PartType.Wedge then -size.Y / 4 else 0
	return BlockParts.frameOf(snout) * Vector3.new(0, down, -size.Z / 2)
end

-- Builds the drawing of the beast `spec` says, pivoted at the origin and without a parent: the
-- caller places it and owns it. With a mutation of Config/BeastLook its neon takes the mutation's
-- accent and it wears the mutation's band. With a clip, it breathes while that clip is Sleep.
function BeastBlocks.build(spec: ClientContext.DrawingSpec): Model
	local model = Instance.new("Model")
	model.Name = spec.name
	local mutationLook = if spec.mutation then BeastLook.Mutations[spec.mutation] else nil
	local accent = if mutationLook then mutationLook.Accent else nil
	local blocks = blocksOf(spec.species)
	local root: BasePart? = nil
	for _, piece in blocks do
		local part = block(piece, model, accent)
		root = root or part
	end
	if accent and blocks[1] then
		block(bandOf(blocks[1], accent), model, accent)
	end
	local primary = assert(root, "BeastBlocks: Config/BeastLook has no blocks")
	-- The pivot is the middle of the server's body, wherever the look puts its first block.
	primary.PivotOffset = primary.CFrame:Inverse()
	model.PrimaryPart = primary
	if spec.clip then
		BlockSleeper.add(model, snoutOf(blocks), spec.clip)
	end
	CreatureLevels.finish(model, spec.size)
	if spec.whole then
		OnePiece.join(model)
	end
	return model
end

return BeastBlocks
