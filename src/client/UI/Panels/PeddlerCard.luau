--!strict
-- PeddlerCard: one thing that the night peddler sells (spec 009, K), as large as a card of the pen: its name, the beast
-- itself or its icon over turning rays, what it does and the button that buys it. The button says why it cannot be
-- pressed for: the coins that are missing, the pen that is full or that the player has it already. What was just
-- bought is celebrated, and a refusal shakes the card.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Peddler = require(ReplicatedStorage.Shared.Types.Peddler)
local Button = require(script.Parent.Parent.Primitives.Button)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Tag = require(script.Parent.Parent.Primitives.Tag)
local Theme = require(script.Parent.Parent.Theme)
local ThemePeddler = require(script.Parent.Parent.ThemePeddler)
local ThemeWindows = require(script.Parent.Parent.ThemeWindows)
local CollectionGem = require(script.Parent.CollectionGem)
local PanelCards = require(script.Parent.PanelCards)
local PanelDrawing = require(script.Parent.PanelDrawing)
local PanelMoves = require(script.Parent.PanelMoves)
local PanelWindow = require(script.Parent.PanelWindow)

type Offer = Peddler.Offer
type Trove = Packages.Trove

local CARD = ThemeWindows.Beast
local COLORS = Theme.Colors
local CENTER = Vector2.new(0.5, 0.5)
local MIDDLE = UDim2.fromScale(0.5, 0.5)
local INNER = UDim2.new(1, -2 * CARD.Padding, 0, 0)
local TEXTS = Copy.Peddler

-- What a card depends on: the coins of the player, whether their pen has room and whether the purchase waits for
-- the server.
export type Status = { read coins: number, read hasRoom: boolean, read isWaiting: boolean }

export type Props = {
	read shelf: number,
	read offer: Offer,
	read beastView: ClientContext.BeastViewController,
	read clock: () -> number,
	read onBuy: () -> (),
}

export type Handle = {
	read place: Frame,
	read update: (offer: Offer, status: Status) -> (),
	-- Draws the beast, if it is one, once its meshes are there, and turns it.
	read sway: (seconds: number) -> (),
	read shake: () -> (),
	read celebrate: () -> (),
	read destroy: () -> (),
}

local PeddlerCard = {}

-- The beast that `offer` sells, or nil.
local function entryOf(offer: Offer): Economy.PenEntry?
	local species = offer.species
	if species == nil or not BeastRegistry.has(species) then
		return nil
	end
	return { species = species, mutation = offer.mutation, size = offer.size }
end

-- The name of what `offer` sells and what it does, for what is no beast.
local function wordsOf(offer: Offer): (string, string)
	if offer.goods == "Drink" then
		return TEXTS.Drink, TEXTS.DrinkEffect
	elseif offer.goods == "Speed" then
		return string.format(TEXTS.Speed, Format.short(offer.amount or 0)), TEXTS.SpeedEffect
	end
	return TEXTS.Chance, TEXTS.ChanceEffect
end

-- The name at the top and, under it, the mutation of a beast in its color.
local function buildNames(face: Frame, name: string, mutation: string?, trove: Trove)
	local title = Label.new(face, { text = name, size = "body" })
	Layers.own(trove, title)
	title.instance.Name = "Title"
	title.instance.Position = UDim2.fromOffset(CARD.Padding, CARD.Padding / 2)
	title.instance.Size = INNER + UDim2.fromOffset(0, CARD.Title)
	title.instance.ZIndex = Layers.Z.Text
	if mutation then
		local look = BeastLook.Mutations[mutation]
		local accent = if look then look.Accent else COLORS.White
		local fill = ColorSequence.new(COLORS.White:Lerp(accent, CARD.Tint), COLORS.White)
		local label = Label.new(face, { text = mutation, size = "small", fill = fill })
		Layers.own(trove, label)
		label.instance.Name = "Mutation"
		label.instance.Position = UDim2.fromOffset(0, CARD.Padding / 2 + CARD.Title - 2)
		label.instance.ZIndex = Layers.Z.Text
	end
end

-- The pill over the button: what a beast makes, after a coin, or what another thing does.
local function buildEffect(face: Frame, text: string, isRate: boolean, trove: Trove)
	local pill = PanelCards.pill(face, "Effect")
	pill.AnchorPoint = Vector2.new(0.5, 1)
	pill.Position = UDim2.new(0.5, 0, 1, -(CARD.Button + 2 * CARD.Padding))
	pill.Size = if isRate
		then UDim2.fromOffset(CARD.RateWidth, CARD.Rate)
		else INNER + UDim2.fromOffset(0, CARD.Rate)
	local left = if isRate then CARD.Rate else CARD.Padding / 2
	if isRate then
		local coin = Icon.new(pill, { name = "Coin", size = CARD.Rate })
		Layers.own(trove, coin)
		coin.instance.ZIndex = Layers.Z.Icon
	end
	local fill = COLORS.Notes.good
	local label =
		Label.new(pill, { text = text, size = if isRate then "body" else "small", fill = fill })
	Layers.own(trove, label)
	label.instance.AnchorPoint = Vector2.new(0, 0.5)
	label.instance.Position = UDim2.new(0, left, 0.5, 0)
	label.instance.Size = UDim2.new(1, -(left + CARD.Padding / 2), 1, -2)
end

-- The room of the picture, between the names and what it does.
local function buildArea(face: Frame): Frame
	local top, bottom = CARD.Title, CARD.Button + CARD.Rate + 2.5 * CARD.Padding
	local area = Layers.frame("Picture", face)
	area.Position = UDim2.fromOffset(0, top)
	area.Size = UDim2.new(1, 0, 1, -(top + bottom))
	area.ZIndex = Layers.Z.Line
	return area
end

-- The beast `entry` in `area`, with the stickers of its size and its mutation; returns what draws it and turns it.
local function buildBeast(
	area: Frame,
	entry: Economy.PenEntry,
	beastView: ClientContext.BeastViewController,
	trove: Trove
): (seconds: number) -> ()
	local size = PanelWindow.tagOf(entry)
	if size then
		local tag = Tag.new(area, size)
		Layers.own(trove, tag)
		tag.instance.AnchorPoint = CENTER
		tag.instance.Position = UDim2.new(0, 38, 1, -18)
	end
	local corner = Layers.frame("Corner", area)
	corner.AnchorPoint = Vector2.one
	corner.Position = UDim2.new(1, -2 * CARD.Padding, 1, 0)
	corner.Size = UDim2.fromOffset(CARD.Gem, CARD.Gem)
	corner.ZIndex = Layers.Z.Sticker
	PanelWindow.markMutation(corner, entry, CARD.Gem, trove)
	local drawing = PanelDrawing.new(area, CARD.From, trove)
	-- Whether it is drawn as its creature, whose meshes may come later: nil before anything is.
	local isCreature: boolean? = nil
	return function(seconds: number)
		local isReady = beastView.isCreature(entry.species)
		if isReady ~= isCreature then
			isCreature = isReady
			drawing.show(beastView.buildDrawing({
				name = entry.species,
				species = entry.species,
				mutation = entry.mutation,
			}))
		end
		drawing.sway(seconds)
	end
end

-- The icon of the goods `goods` in `area`, over rays that turn.
local function buildIcon(area: Frame, goods: Peddler.Goods, trove: Trove)
	local square = Layers.frame("Square", area)
	square.AnchorPoint, square.Position = CENTER, MIDDLE
	square.Size = UDim2.fromScale(ThemePeddler.Picture, ThemePeddler.Picture)
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.Parent = square
	local rays = { color = COLORS.White, share = ThemePeddler.Rays, fade = ThemePeddler.RaysFade }
	CollectionGem.rays(square, rays, trove)
	local icon = Icon.new(square, {
		name = ThemePeddler.Goods[goods].Icon,
		size = ThemePeddler.PictureSize,
	})
	Layers.own(trove, icon)
	icon.instance.Size = UDim2.fromScale(1, 1)
	icon.instance.Rotation = Theme.Sizes.WindowIcon.Tilt
	icon.instance.ZIndex = Layers.Z.Icon
end

local function buildBuy(face: Frame, onPress: () -> (), trove: Trove): Button.Handle
	local buy =
		Button.new(face, { text = "", theme = "cash", style = "Glossy", onActivated = onPress })
	Layers.own(trove, buy)
	buy.instance.Name = "BuyButton"
	buy.instance.AnchorPoint = Vector2.new(0.5, 1)
	buy.instance.Position = UDim2.new(0.5, 0, 1, -CARD.Padding)
	buy.instance.Size = INNER + UDim2.fromOffset(0, CARD.Button)
	buy.instance.ZIndex = Layers.Z.Text
	return buy
end

-- Writes on `buy` what a press on `offer` does for the player of `status`; returns whether it buys.
local function write(buy: Button.Handle, offer: Offer, status: Status): boolean
	local missing = offer.price - status.coins
	local text, theme, icon = Format.short(offer.price), "cash", "Coin" :: string?
	if offer.isSold then
		text, theme, icon = TEXTS.Sold, "green", "Check"
	elseif status.isWaiting then
		text, icon = TEXTS.Buying, nil
	elseif offer.goods == "Beast" and not status.hasRoom then
		text, theme, icon = TEXTS.PenFull, "gray", nil
	elseif missing > 0 then
		text, theme, icon = string.format(Copy.Panels.Missing, Format.shortUp(missing)), "red", nil
	end
	buy.setText(text)
	buy.setTheme(theme)
	buy.setIcon(icon)
	buy.setWaiting(status.isWaiting)
	buy.setDisabled(offer.isSold)
	return theme == "cash"
end

-- The card, painted by the rarity of a beast or by the goods, with its names, its picture and what it does.
local function buildFace(
	shelf: Instance,
	props: Props,
	trove: Trove
): (PanelCards.Card, Frame, (seconds: number) -> ())
	local offer, entry = props.offer, entryOf(props.offer)
	local colors = if entry
		then Theme.Rarities[BeastRegistry.get(entry.species).rarity].Face
		else (ThemePeddler.Goods[offer.goods] or ThemePeddler.Goods.Chance).Face
	local size = UDim2.new(0, CARD.Width, 1, 0)
	local card = PanelCards.new(shelf, `Shelf{props.shelf}Card`, size, colors)
	trove:Add(card.place)
	card.place.LayoutOrder = props.shelf
	local face = card.face
	local area = buildArea(face)
	local sway = function(_seconds: number) end
	if entry then
		buildNames(face, BeastRegistry.get(entry.species).name, entry.mutation, trove)
		buildEffect(face, PanelWindow.rateOf(entry), true, trove)
		sway = buildBeast(area, entry, props.beastView, trove)
	else
		local name, effect = wordsOf(offer)
		buildNames(face, name, nil, trove)
		buildEffect(face, effect, false, trove)
		buildIcon(area, offer.goods, trove)
	end
	return card, area, sway
end

-- Builds the card of `props.offer` in `shelf`; its button calls `props.onBuy` when it buys.
function PeddlerCard.new(shelf: Instance, props: Props): Handle
	local trove = Trove.new()
	local card, picture, sway = buildFace(shelf, props, trove)
	local face = card.face
	local canBuy = false
	local shake = PanelMoves.shaker(face, trove)
	local buy = buildBuy(
		face,
		PanelWindow.once(props.clock, function()
			if canBuy then
				props.onBuy()
			else
				shake()
			end
		end),
		trove
	)
	buy.instance.SelectionOrder = props.shelf
	return table.freeze({
		place = card.place,
		update = function(offer: Offer, status: Status)
			canBuy = write(buy, offer, status)
		end,
		sway = sway,
		shake = shake,
		celebrate = PanelMoves.celebration(face, { picture }, trove),
		destroy = function()
			trove:Destroy()
		end,
	})
end

return PeddlerCard
