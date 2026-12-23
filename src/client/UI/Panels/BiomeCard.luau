--!strict
-- BiomeCard: one card of the biomes panel: a view of the biome as it is in the game, over its icon with
-- rays turning behind (which show while the view does not), its name, its obstacles and, while it is closed, how much of its price the player has and
-- the button that unlocks it, which says how many coins are missing while there are not enough. A
-- padlock or a check over the picture says which.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Format = require(ReplicatedStorage.Shared.Infra.Format)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Assets = require(script.Parent.Parent.Assets)
local Motion = require(script.Parent.Parent.Motion)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Button = require(script.Parent.Parent.Primitives.Button)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local ProgressBar = require(script.Parent.Parent.Primitives.ProgressBar)
local Theme = require(script.Parent.Parent.Theme)
local BiomeUnlock = require(script.Parent.BiomeUnlock)

local COLORS = Theme.Colors
local SIZES = Theme.Sizes
local CARD = Theme.Biomes
local GAP = Theme.Panels.Gap
local CENTER = Vector2.new(0.5, 0.5)
local LEFT = CARD.Picture + 3 * GAP
local RIGHT = CARD.Button.X + 3 * GAP

-- What a card offers: the biome is open, on sale, or waits for the one before it.
export type Offer = "open" | "unlock" | "needs"

export type Props = {
	read biome: string,
	-- The biome before it, which has to be open first; nil for the first one.
	read previous: string?,
	read obstacles: string,
	-- nil for the first biome, which nobody buys.
	read price: number?,
	read order: number,
	read onUnlock: () -> (),
}

export type Handle = {
	-- Writes the card for what it offers and the player's balance; `buying` while the purchase of
	-- this biome waits for the server, with the button off.
	read update: (offer: Offer, coins: number, buying: boolean) -> (),
	-- Plays the moment the player opened the biome.
	read celebrate: () -> (),
}

local BiomeCard = {}

-- Rays that turn behind the icon of `picture`, inside its edges.
local function buildRays(picture: Frame, trove: Packages.Trove)
	local clip = Layers.frame("Rays", picture)
	clip.ClipsDescendants = true
	local rays = Instance.new("ImageLabel")
	rays.Name = "Sunburst"
	rays.BackgroundTransparency = 1
	rays.Image = Assets.Textures.Sunburst
	rays.ImageTransparency = CARD.RaysFade
	rays.AnchorPoint = CENTER
	rays.Position = UDim2.fromScale(0.5, 0.5)
	rays.Size = UDim2.fromScale(CARD.Rays, CARD.Rays)
	rays.Parent = clip
	local stopSpin = Motion.spin(rays)
	trove:Add(function()
		stopSpin()
	end)
end

-- The view `image` of the biome, up to the edges of `picture`.
local function buildPortrait(picture: Frame, image: string)
	local portrait = Instance.new("ImageLabel")
	portrait.Name = "Portrait"
	portrait.BackgroundTransparency = 1
	portrait.Image = image
	portrait.ScaleType = Enum.ScaleType.Crop
	portrait.Size = UDim2.fromScale(1, 1)
	portrait.ZIndex = Layers.Z.Line
	Layers.corner(portrait, SIZES.Bar.Corner)
	portrait.Parent = picture
end

-- Rays and, over them, the icon of `biome`.
local function buildEmblem(picture: Frame, biome: string, trove: Packages.Trove)
	Layers.studs(picture, true)
	buildRays(picture, trove)
	local icon = Icon.new(picture, { name = biome, size = CARD.Icon })
	Layers.own(trove, icon)
	icon.instance.AnchorPoint = CENTER
	icon.instance.Position = UDim2.fromScale(0.5, 0.5)
	icon.instance.Rotation = SIZES.WindowIcon.Tilt / 2
	icon.instance.ZIndex = Layers.Z.Line
end

-- The icon `name` as a badge over the corner of `picture`.
local function buildBadge(picture: Frame, name: string, trove: Packages.Trove): Frame
	local badge = Icon.new(picture, { name = name, size = CARD.Badge })
	Layers.own(trove, badge)
	badge.instance.Name = `{name}Badge`
	badge.instance.AnchorPoint = CENTER
	badge.instance.Position = UDim2.new(1, -GAP, 1, -GAP)
	badge.instance.ZIndex = Layers.Z.Sticker
	return badge.instance
end

-- The picture at the left of the card: the colors of the biome under its view or its emblem.
-- Returns it with the shade of a closed biome.
local function buildPicture(card: Frame, biome: string, trove: Packages.Trove): (Frame, Frame)
	local picture = Layers.frame("Picture", card)
	-- Placed by its center, around which it springs when the biome opens.
	picture.AnchorPoint = CENTER
	picture.Position = UDim2.new(0, GAP * 1.5 + CARD.Picture / 2, 0.5, 0)
	picture.Size = UDim2.fromOffset(CARD.Picture, CARD.Picture)
	Layers.corner(picture, SIZES.Bar.Corner)
	Layers.paint(picture, CARD.Scenes[biome] or COLORS.IconTile)
	Layers.stroke(picture, COLORS.StrokeDark, SIZES.Slot.Stroke)
	buildEmblem(picture, biome, trove)
	local portrait = CARD.Portraits[biome]
	if portrait then
		buildPortrait(picture, portrait)
	end
	Layers.line(picture, SIZES.Slot.Inset / 2, COLORS.White, SIZES.Bevel.Fade)

	local shade = Layers.frame("Shade", picture)
	shade.BackgroundTransparency = CARD.Shade
	shade.BackgroundColor3 = COLORS.Black
	shade.ZIndex = Layers.Z.Shadow
	Layers.corner(shade, SIZES.Bar.Corner)
	return picture, shade
end

-- A label of `size` in the middle of the card, `top` px from its top and `height` px high.
local function word(
	card: Frame,
	trove: Packages.Trove,
	props: Label.Props,
	place: { read top: number, read height: number }
): Label.Handle
	local label = Label.new(card, props)
	Layers.own(trove, label)
	label.instance.Position = UDim2.fromOffset(LEFT, place.top)
	label.instance.Size = UDim2.new(1, -(LEFT + RIGHT), 0, place.height)
	return label
end

-- The name, the obstacles under it and the bar of the price under them.
local function buildWords(card: Frame, props: Props, trove: Packages.Trove): ProgressBar.Handle
	local body = SIZES.Text.body.Height
	word(
		card,
		trove,
		{ text = props.biome, size = "body", align = "left" },
		{ top = GAP, height = body }
	)
	word(
		card,
		trove,
		{ text = props.obstacles, size = "small", align = "left" },
		{ top = GAP + body, height = CARD.Lines }
	)
	local bar = ProgressBar.new(card, { tone = "calm" })
	Layers.own(trove, bar)
	bar.instance.Name = "Price"
	bar.instance.AnchorPoint = Vector2.new(0, 1)
	bar.instance.Position = UDim2.new(0, LEFT, 1, -GAP)
	bar.instance.Size = UDim2.new(1, -(LEFT + RIGHT), 0, CARD.Bar)
	return bar
end

-- The place at the right of the card, which pulses as one, with the button that unlocks the biome,
-- and the word that takes its place once it is open.
local function buildAction(
	card: Frame,
	props: Props,
	trove: Packages.Trove
): (UIScale, Button.Handle, Frame)
	local holder = Layers.frame("Action", card)
	holder.AnchorPoint = Vector2.new(1, 0.5)
	holder.Position = UDim2.new(1, -GAP * 1.5, 0.5, 0)
	holder.Size = UDim2.fromOffset(CARD.Button.X, CARD.Button.Y)
	local scale = Instance.new("UIScale")
	scale.Parent = holder
	local button = Button.new(
		holder,
		{ text = "Unlock", theme = "cash", style = "Glossy", onActivated = props.onUnlock }
	)
	Layers.own(trove, button)
	button.instance.Name = "UnlockButton"
	button.instance.Size = UDim2.fromScale(1, 1)
	local open = Label.new(holder, { text = "Open", size = "body" })
	Layers.own(trove, open)
	open.instance.Name = "OpenLabel"
	open.instance.AnchorPoint = CENTER
	open.instance.Position = UDim2.fromScale(0.5, 0.5)
	open.instance.Size = UDim2.fromScale(1, 1)
	return scale, button, open.instance
end

-- The card itself: dark glass with studs and a light inner line, like the rows of the upgrades.
local function buildCard(list: Instance, props: Props, trove: Packages.Trove): Frame
	local card: Frame = trove:Add(Layers.frame(`{props.biome}Card`, nil))
	card.LayoutOrder = props.order
	card.Size = UDim2.new(1, 0, 0, CARD.Height)
	card.BackgroundTransparency = SIZES.Slot.Fade
	card.BackgroundColor3 = COLORS.Slot
	Layers.corner(card, SIZES.Window.Corner)
	Layers.stroke(card, COLORS.SlotStroke, SIZES.Outline)
	Layers.studs(card, true)
	Layers.line(card, SIZES.Outline, COLORS.SlotLine, SIZES.Slot.LineFade)
	card.Parent = list
	return card
end

-- What the button of a closed biome says: the wait, what it needs or the coins still missing, so
-- the player knows before a tap.
local function buttonText(props: Props, offer: Offer, missing: number, buying: boolean): string
	if buying then
		return "Unlocking..."
	end
	if offer == "needs" then
		return `Needs {props.previous or ""}`
	end
	return if missing > 0 then `Need {Format.thousands(missing)}` else "Unlock"
end

-- Builds the card in `list`, owned by `trove`, and returns its handle.
function BiomeCard.new(list: Instance, props: Props, trove: Packages.Trove): Handle
	local card = buildCard(list, props, trove)
	local picture, shade = buildPicture(card, props.biome, trove)
	local lock, check = buildBadge(picture, "Lock", trove), buildBadge(picture, "Check", trove)
	local bar = buildWords(card, props, trove)
	local scale, button, open = buildAction(card, props, trove)
	local price = props.price or 0
	bar.setText(`{Format.thousands(price)} coins`)
	local pulse: Pulse.Holder = {}
	trove:Add(function()
		Pulse.toggle(pulse, scale, false)
	end)
	return table.freeze({
		celebrate = BiomeUnlock.new({ card = card, picture = picture, open = open }, trove),
		-- A biome the player cannot pay yet keeps a gray button that answers: the refusal tells
		-- them why.
		update = function(offer: Offer, coins: number, buying: boolean)
			local closed, payable = offer ~= "open", offer == "unlock" and coins >= price
			shade.Visible, lock.Visible, check.Visible = closed, closed, not closed
			open.Visible = not closed
			button.instance.Visible = closed
			button.setText(buttonText(props, offer, price - coins, buying))
			button.setTheme(if payable then "cash" else "gray")
			button.setDisabled(offer == "needs" or buying)
			bar.instance.Visible = closed
			bar.setValue(if price > 0 then coins / price else 1)
			Pulse.toggle(pulse, scale, payable and not buying)
		end,
	})
end

return BiomeCard
