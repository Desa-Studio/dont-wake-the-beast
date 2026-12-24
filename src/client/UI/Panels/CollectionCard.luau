--!strict
-- CollectionCard: the card of a species in the collection panel. Of one the player delivered: the
-- beast over the panel of its rarity, with rays that turn for the rarest, its name, the coins it
-- makes and the gems of the mutations they got; a tap has it hop. Of any other: its shadow with a "?"
-- inside a dashed border, and its rarity. While the species has coins to collect, a sign says how many
-- and the tap collects them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Assets = require(script.Parent.Parent.Assets)
local Motion = require(script.Parent.Parent.Motion)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local CollectionDrawing = require(script.Parent.CollectionDrawing)
local CollectionGem = require(script.Parent.CollectionGem)
local CollectionReward = require(script.Parent.CollectionReward)
local PanelWindow = require(script.Parent.PanelWindow)

local COLORS = Theme.Colors
local SIZES = Theme.Sizes
local CARD = Theme.Collection.Card
local MISSING = Theme.Collection.Missing
local WAITING = Theme.Collection.Waiting
local PLATE = CARD.Name + CARD.Gems
local BESIDE = CARD.Beside
-- The rarities with rays behind the beast.
local SHINING: { [Beast.Rarity]: boolean } = { Epic = true, Legendary = true }
table.freeze(SHINING)

export type Props = {
	read species: Beast.Species,
	read order: number,
	read size: Vector2,
	-- The mutations, in the order of their gems.
	read mutations: { Beast.Mutation },
	read beastView: ClientContext.BeastViewController,
	-- A tap while the species has coins to collect.
	read onClaim: () -> (),
}

export type Handle = {
	-- Shows the card of a species delivered in `forms` (Types/Collection.Form), or never with nil, with
	-- `coins` to collect, or none with 0; `isWaiting` while the server answers a claim.
	read update: (forms: { [string]: boolean }?, coins: number, isWaiting: boolean) -> (),
	-- The coins were paid: sparks and a hop.
	read celebrate: () -> (),
	-- Draws the creature of the species once it can be.
	read refresh: () -> (),
	read setSize: (size: Vector2) -> (),
}

local CollectionCard = {}

-- A ground named `name` that covers `body`, rounded like it, in `colors`.
local function buildGround(body: Frame, name: string, colors: ColorSequence): Frame
	local ground = Layers.frame(name, body)
	Layers.corner(ground, CARD.Corner)
	Layers.paint(ground, colors)
	return ground
end

-- A frame over `ground` that cuts what is in it at its edges.
local function buildClip(ground: Frame): Frame
	local clip = Layers.frame("Rays", ground)
	clip.ClipsDescendants = true
	return clip
end

-- The panel of `rarity`, with its texture of studs and, for the rarest, its rays.
local function buildFound(body: Frame, rarity: Beast.Rarity, trove: Packages.Trove): Frame
	local ground = buildGround(body, "Found", Theme.Rarities[rarity].Face)
	local texture = Instance.new("ImageLabel")
	texture.Name = "Texture"
	texture.BackgroundTransparency = 1
	texture.Image = Assets.Textures[`Panel{rarity}`]
	texture.ImageTransparency = CARD.TextureFade
	texture.ScaleType = Enum.ScaleType.Crop
	texture.Size = UDim2.fromScale(1, 1)
	Layers.corner(texture, CARD.Corner)
	texture.Parent = ground
	if SHINING[rarity] then
		CollectionGem.rays(
			buildClip(ground),
			{ color = COLORS.White, share = CARD.Rays, fade = CARD.RaysFade },
			trove
		)
	end
	Layers.stroke(ground, COLORS.StrokeDark, CARD.Stroke)
	Layers.line(ground, CARD.Inset, COLORS.White, SIZES.Bevel.Fade)
	return ground
end

-- How long the longest side of a card is, on a phone or not.
local LONGEST = math.max(Theme.Collection.Wide.Card.Y, Theme.Collection.Compact.Card.X)

-- Dashes along one edge of `parent`, at `place` and in `size`: in a row, or one over the other.
local function buildDashes(parent: Frame, place: UDim2, size: UDim2, isRow: boolean)
	local edge = Layers.frame("Dashes", parent)
	edge.Position = place
	edge.Size = size
	edge.ClipsDescendants = true
	edge.ZIndex = Layers.Z.Line
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = if isRow
		then Enum.FillDirection.Horizontal
		else Enum.FillDirection.Vertical
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, MISSING.DashGap)
	layout.Parent = edge
	local long, thick = MISSING.Dash.X, MISSING.Dash.Y
	-- As many as the largest card has room for: a smaller one cuts the ones at the ends.
	for _ = 1, LONGEST // (long + MISSING.DashGap) do
		local dash = Layers.frame("Dash", edge)
		dash.BackgroundTransparency = MISSING.DashFade
		dash.BackgroundColor3 = COLORS.White
		dash.Size = UDim2.fromOffset(if isRow then long else thick, if isRow then thick else long)
	end
end

-- The ground of a species the player never had, with its dashed border.
local function buildMissing(body: Frame): Frame
	local ground = buildGround(body, "Missing", MISSING.Ground)
	Layers.studs(ground, true)
	Layers.stroke(ground, COLORS.StrokeDark, CARD.Stroke)
	local inset, thick = MISSING.DashInset, MISSING.Dash.Y
	local along, across = UDim2.new(1, -2 * inset, 0, thick), UDim2.new(0, thick, 1, -2 * inset)
	buildDashes(ground, UDim2.fromOffset(inset, inset), along, true)
	buildDashes(ground, UDim2.new(0, inset, 1, -inset - thick), along, true)
	buildDashes(ground, UDim2.fromOffset(inset, inset), across, false)
	buildDashes(ground, UDim2.new(1, -inset - thick, 0, inset), across, false)
	return ground
end

-- The dark plate at the bottom of the card, where the words and the gems are read.
local function buildPlate(body: Frame): Frame
	local plate = Layers.frame("Plate", body)
	plate.AnchorPoint = Vector2.new(1, 1)
	plate.Position = UDim2.new(1, -CARD.Inset, 1, -CARD.Inset)
	plate.BackgroundTransparency = CARD.PlateFade
	plate.BackgroundColor3 = COLORS.Slot
	plate.ZIndex = Layers.Z.Line
	Layers.corner(plate, CARD.Corner - CARD.Inset)
	return plate
end

-- The name of the species, or its rarity in its color, over the gems.
local function buildWords(
	plate: Frame,
	species: Beast.Species,
	trove: Packages.Trove
): (Frame, Frame)
	local name = Label.new(plate, { text = species.name, size = "small" })
	local rarity = Label.new(
		plate,
		{ text = species.rarity, size = "small", fill = Theme.Rarities[species.rarity].Label }
	)
	for _, label in { name, rarity } do
		Layers.own(trove, label)
		label.instance.AnchorPoint = Vector2.new(0.5, 0)
		label.instance.Position = UDim2.fromScale(0.5, 0)
	end
	name.instance.Name, rarity.instance.Name = "SpeciesName", "Rarity"
	return name.instance, rarity.instance
end

-- One gem per mutation at the bottom of `plate`, by name.
local function buildGems(
	plate: Frame,
	mutations: { Beast.Mutation },
	trove: Packages.Trove
): { [string]: CollectionGem.Handle }
	local row = Layers.frame("Gems", plate)
	row.AnchorPoint = Vector2.new(0, 1)
	row.Position = UDim2.fromScale(0, 1)
	row.Size = UDim2.new(1, 0, 0, CARD.Gems)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, CARD.GemGap)
	layout.Parent = row
	local gems = {}
	for order, mutation in mutations do
		local gem = CollectionGem.new(row, mutation, CARD.Gem, trove)
		gem.instance.LayoutOrder = order
		gems[mutation] = gem
	end
	return gems
end

-- The pill with the coins per second the species makes, as wide as its text asks for and the card
-- lets it be.
local function buildRate(body: Frame, species: Beast.Species, trove: Packages.Trove): Frame
	local text = PanelWindow.rateOf({ species = species.id })
	local taken = CARD.RateIcon + CARD.RateGap + CARD.RateEnd
	local pill = Layers.frame("Rate", body)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(taken + #text * CARD.RateLetter, CARD.Rate)
	limit.Parent = pill
	pill.BackgroundTransparency = CARD.RateFade
	pill.BackgroundColor3 = COLORS.Slot
	pill.ZIndex = Layers.Z.Text
	Layers.corner(pill, CARD.Rate / 2)
	local coin = Icon.new(pill, { name = "Coin", size = CARD.RateIcon })
	Layers.own(trove, coin)
	coin.instance.Position = UDim2.fromOffset(CARD.RateStart, (CARD.Rate - CARD.RateIcon) / 2)
	local rate = Label.new(pill, { text = text, size = "small", align = "left" })
	Layers.own(trove, rate)
	rate.instance.Position = UDim2.fromOffset(CARD.RateIcon + CARD.RateGap, 0)
	rate.instance.Size = UDim2.new(1, -taken, 1, 0)
	return pill
end

-- Where the beast is drawn, over the plate, with the "?" of one the player never had in its corner:
-- its shadow is the hint.
local function buildStage(body: Frame): (Frame, Frame)
	local stage = Layers.frame("Stage", body)
	stage.Position = UDim2.fromOffset(CARD.Inset, CARD.Inset)
	stage.ZIndex = Layers.Z.Shadow
	local unknown = Layers.text(stage, {
		name = "Unknown",
		text = Copy.Collection.Unknown,
		font = Theme.Fonts.Heavy,
		size = CARD.Unknown,
		stroke = SIZES.Text.body.Stroke,
		tint = COLORS.StrokeDark,
		extruded = false,
		fill = COLORS.TextFill,
	})
	unknown.box.Size = UDim2.fromOffset(CARD.Unknown, CARD.Unknown)
	unknown.box.Position = UDim2.fromOffset(CARD.Inset, CARD.Inset)
	return stage, unknown.box
end

-- The pieces of a card whose place depends on its shape.
type Pieces = {
	read stage: Frame,
	read rate: Frame,
	read plate: Frame,
	read name: Frame,
	read rarity: Frame,
}

-- Puts `pieces` in a card of `size`: the beast between the coins and the words or, in a card that lies
-- down, at the left of both.
local function arrange(pieces: Pieces, size: Vector2)
	local inner = size - 2 * CARD.Inset * Vector2.one
	local isLying = size.X > size.Y * BESIDE.Ratio
	local words = if isLying then inner.X - math.min(inner.Y, inner.X - BESIDE.Words) else inner.X
	local tall = if isLying then BESIDE.Name else CARD.Name
	-- Of the card less its edges, so that they follow it: what the beast leaves, or all of it.
	local left = inner.X - words
	pieces.plate.Size = UDim2.new(1, -2 * CARD.Inset - left, 0, tall + CARD.Gems)
	pieces.rate.Position = UDim2.fromOffset(CARD.Inset + left, CARD.Inset)
	pieces.rate.Size = UDim2.new(1, -2 * CARD.Inset - left, 0, CARD.Rate)
	pieces.stage.Size = if isLying
		then UDim2.new(0, left, 1, -2 * CARD.Inset)
		else UDim2.new(1, -2 * CARD.Inset, 1, -PLATE - 2 * CARD.Inset)
	local spill = if size.X < CARD.Narrow then CARD.NameSpill else 0
	pieces.name.Size = UDim2.new(1, 2 * spill, 0, tall)
	pieces.rarity.Size = pieces.name.Size
end

-- The pill of the coins and the plate with the words, around `stage`.
local function buildPieces(
	body: Frame,
	stage: Frame,
	species: Beast.Species,
	trove: Packages.Trove
): Pieces
	local rate, plate = buildRate(body, species, trove), buildPlate(body)
	local name, rarity = buildWords(plate, species, trove)
	return { stage = stage, rate = rate, plate = plate, name = name, rarity = rarity }
end

-- Has a card move under the pointer and the finger, and calls `onTap` with each tap.
local function listen(pressable: Layers.Pressable, onTap: () -> (), trove: Packages.Trove)
	local button = pressable.button
	local motion = Motion.bindButton({ instance = button, scale = pressable.scale, trove = trove })
	Layers.wire(button, trove, {
		hover = motion.hover,
		press = motion.press,
		release = motion.release,
		activate = function(inputType: Enum.UserInputType?)
			motion.tap(inputType)
			onTap()
		end,
	})
end

-- Builds the card in `row`, as one of a species the player never had, owned by `trove`.
function CollectionCard.new(row: Instance, props: Props, trove: Packages.Trove): Handle
	local species = props.species
	local pressable = Layers.pressable(`{species.id}Card`, props.size, CARD.Corner)
	local button: ImageButton, body = trove:Add(pressable.button), pressable.body
	trove:Add(pressable.ring)
	button.LayoutOrder = props.order
	local found, missing = buildFound(body, species.rarity, trove), buildMissing(body)
	local stage, unknown = buildStage(body)
	local drawing = CollectionDrawing.new(stage, species.id, props.beastView, trove)
	local pieces = buildPieces(body, stage, species, trove)
	local rate, plate, name, rarity = pieces.rate, pieces.plate, pieces.name, pieces.rarity
	local gems = buildGems(plate, props.mutations, trove)
	local reward = CollectionReward.new(stage, trove)
	local isFound, canClaim = false, false
	listen(pressable, function()
		if canClaim then
			props.onClaim()
		elseif isFound then
			drawing.hop()
		end
	end, trove)
	local function update(forms: { [string]: boolean }?, coins: number, isWaiting: boolean)
		isFound = forms ~= nil
		canClaim = isFound and coins > 0 and not isWaiting
		reward.update(if isFound then coins else 0, isWaiting)
		found.Visible, name.Visible, rate.Visible = isFound, isFound, isFound
		missing.Visible, rarity.Visible, unknown.Visible = not isFound, not isFound, not isFound
		drawing.setFound(isFound)
		for mutation, gem in gems do
			gem.setFound(forms ~= nil and forms[mutation] == true)
		end
	end
	local function setSize(size: Vector2)
		button.Size = UDim2.fromOffset(size.X, size.Y)
		arrange(pieces, size)
	end
	local function celebrate()
		reward.burst()
		drawing.hop()
	end
	setSize(props.size)
	update(nil, 0, false)
	button.Parent = row
	return table.freeze({
		update = update,
		celebrate = celebrate,
		refresh = drawing.refresh,
		setSize = setSize,
	})
end

-- Builds a gray card that glows, for before the server says what the player has. Returns the function
-- that gives it another size.
function CollectionCard.waiting(
	row: Instance,
	order: number,
	size: Vector2,
	trove: Packages.Trove
): (size: Vector2) -> ()
	local card: Frame = trove:Add(Layers.frame("WaitingCard", nil))
	card.LayoutOrder = order
	card.Size = UDim2.fromOffset(size.X, size.Y)
	local ground = buildGround(card, "Ground", WAITING.Ground)
	Layers.studs(ground, true)
	CollectionGem.rays(
		buildClip(ground),
		{ color = COLORS.White, share = CARD.Rays, fade = WAITING.RaysFade },
		trove
	)
	Layers.stroke(ground, COLORS.StrokeDark, CARD.Stroke)
	local glow = Layers.line(ground, CARD.Inset, COLORS.White, SIZES.Bevel.Fade)
	local stopPulse = Motion.pulse(glow)
	trove:Add(function()
		stopPulse()
	end)
	card.Parent = row
	return function(new: Vector2)
		card.Size = UDim2.fromOffset(new.X, new.Y)
	end
end

return CollectionCard
