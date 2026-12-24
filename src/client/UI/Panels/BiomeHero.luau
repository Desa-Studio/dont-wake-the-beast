--!strict
-- BiomeHero: the biome the player looks at in the window of the biomes, large: a view of it as it is in
-- the game, its name, its obstacles and, while it is closed, how much of its price the player has and the
-- button that unlocks it, which says what is missing. A padlock or a check over the view says which.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Button = require(script.Parent.Parent.Primitives.Button)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local ProgressBar = require(script.Parent.Parent.Primitives.ProgressBar)
local Theme = require(script.Parent.Parent.Theme)
local ThemeWindows = require(script.Parent.Parent.ThemeWindows)
local PanelCards = require(script.Parent.PanelCards)
local PanelMoves = require(script.Parent.PanelMoves)

local COLORS = Theme.Colors
local SIZES = Theme.Sizes
local HERO = ThemeWindows.Biome
local VIEWS = Theme.Biomes
local CENTER = Vector2.new(0.5, 0.5)
local TEXTS = Copy.Panels.Biome

-- What a biome offers: it is open, on sale, or waits for the one before it.
export type Offer = "open" | "unlock" | "needs"

export type Status = {
	read biome: string,
	-- The biome before it, which has to be open first; nil for the first one.
	read previous: string?,
	read obstacles: string,
	-- 0 for the first biome, which nobody buys.
	read price: number,
	read offer: Offer,
	read coins: number,
	-- Whether its purchase waits for the server.
	read isBuying: boolean,
}

export type Handle = {
	read face: Frame,
	read update: (status: Status) -> (),
	-- Plays the moment the player opened the biome.
	read celebrate: () -> (),
	read shake: () -> (),
}

-- What changes in it.
type Parts = {
	paint: UIGradient,
	portrait: ImageLabel,
	lock: Frame,
	check: Frame,
	name: Layers.Text,
	obstacles: Label.Handle,
	bar: ProgressBar.Handle,
	button: Button.Handle,
	buttonScale: UIScale,
	open: Frame,
	pulse: Pulse.Holder,
}

local BiomeHero = {}

local function buildBadge(picture: Frame, name: string, trove: Packages.Trove): Frame
	local badge = Icon.new(picture, { name = name, size = HERO.Badge })
	Layers.own(trove, badge)
	badge.instance.Name = `{name}Badge`
	badge.instance.AnchorPoint = CENTER
	badge.instance.Position = UDim2.new(1, -HERO.Badge / 2, 1, -HERO.Badge / 2)
	badge.instance.ZIndex = Layers.Z.Sticker
	return badge.instance
end

-- The view of the biome at the left of `face`, inside its edges.
local function buildPicture(face: Frame): (Frame, ImageLabel)
	local picture = Layers.frame("Picture", face)
	picture.AnchorPoint = CENTER
	picture.Position = UDim2.new(HERO.Picture / 2, HERO.Inner / 2, 0.5, 0)
	picture.Size = UDim2.new(HERO.Picture, -HERO.Inner, 1, -2 * HERO.Inner)
	picture.ZIndex = Layers.Z.Text
	Layers.corner(picture, SIZES.Bar.Corner)
	Layers.stroke(picture, COLORS.StrokeDark, SIZES.Slot.Stroke)
	local portrait = Instance.new("ImageLabel")
	portrait.Name = "Portrait"
	portrait.BackgroundTransparency = 1
	portrait.ScaleType = Enum.ScaleType.Crop
	portrait.Size = UDim2.fromScale(1, 1)
	Layers.corner(portrait, SIZES.Bar.Corner)
	portrait.Parent = picture
	Layers.line(picture, SIZES.Slot.Inset / 2, COLORS.White, SIZES.Bevel.Fade)
	return picture, portrait
end

-- The name and the obstacles at the top of `words`, and the bar of the price over its button.
local function buildWords(
	words: Frame,
	trove: Packages.Trove
): (Layers.Text, Label.Handle, ProgressBar.Handle)
	local name = Layers.text(words, {
		name = "BiomeName",
		text = "",
		font = Theme.Fonts.Heavy,
		size = HERO.TitleText,
		stroke = SIZES.Text.title.Stroke,
		tint = COLORS.StrokeDark,
		extruded = true,
		align = Enum.TextXAlignment.Left,
		fill = COLORS.TextFill,
	})
	name.box.Size = UDim2.new(1, 0, 0, HERO.Title)
	local obstacles = Label.new(words, { text = "", size = "small", align = "left" })
	Layers.own(trove, obstacles)
	obstacles.instance.Position = UDim2.fromOffset(0, HERO.Title)
	obstacles.instance.Size = UDim2.new(1, 0, 0, HERO.Lines)
	local bar = ProgressBar.new(words, { tone = "calm" })
	Layers.own(trove, bar)
	bar.instance.Name = "Price"
	bar.instance.AnchorPoint = Vector2.new(0, 1)
	bar.instance.Position = UDim2.new(0, 0, 1, -(HERO.Button + HERO.Gap))
	bar.instance.Size = UDim2.new(1, 0, 0, HERO.Bar)
	return name, obstacles, bar
end

-- The button at the foot of `words`, which pulses with its holder, and the word that takes its place once
-- the biome is open.
local function buildAction(
	words: Frame,
	onPress: () -> (),
	trove: Packages.Trove
): (UIScale, Button.Handle, Frame)
	local holder = Layers.frame("Action", words)
	holder.AnchorPoint = CENTER
	holder.Position = UDim2.new(0.5, 0, 1, -HERO.Button / 2)
	holder.Size = UDim2.new(1, 0, 0, HERO.Button)
	local scale = Instance.new("UIScale")
	scale.Parent = holder
	local button =
		Button.new(holder, { text = "", theme = "cash", style = "Glossy", onActivated = onPress })
	Layers.own(trove, button)
	button.instance.Name = "UnlockButton"
	button.instance.Size = UDim2.fromScale(1, 1)
	local open = PanelCards.pill(holder, "OpenLabel")
	open.AnchorPoint = CENTER
	open.Position = UDim2.fromScale(0.5, 0.5)
	local label = Label.new(open, { text = TEXTS.Open, size = "body", fill = COLORS.Notes.good })
	Layers.own(trove, label)
	label.instance.AnchorPoint = Vector2.new(0, 0.5)
	label.instance.Position = UDim2.fromScale(0, 0.5)
	return scale, button, open
end

-- What the button of a closed biome says: the wait, what it needs or the coins still missing, so that the
-- player knows before a tap.
local function buttonText(status: Status): string
	if status.isBuying then
		return TEXTS.Unlocking
	elseif status.offer == "needs" then
		return string.format(TEXTS.Needs, status.previous or "")
	end
	local missing = status.price - status.coins
	return if missing > 0
		then string.format(Copy.Panels.Missing, Format.priceUp(missing))
		else TEXTS.Unlock
end

local function update(parts: Parts, status: Status)
	local isClosed = status.offer ~= "open"
	local canPay = status.offer == "unlock" and status.coins >= status.price
	parts.paint.Color = VIEWS.Scenes[status.biome] or COLORS.IconTile
	parts.portrait.Image = VIEWS.Portraits[status.biome] or ""
	Layers.write(parts.name, status.biome)
	parts.obstacles.setText(status.obstacles)
	parts.lock.Visible, parts.check.Visible = isClosed, not isClosed
	parts.open.Visible = not isClosed
	parts.bar.instance.Visible = isClosed
	parts.bar.setValue(if status.price > 0 then status.coins / status.price else 1)
	parts.bar.setText(string.format(TEXTS.Price, Format.price(status.price)))
	local button = parts.button
	button.instance.Visible = isClosed
	button.setText(buttonText(status))
	-- One the player cannot pay yet, or that waits for another, is gray and answers: it tells them why.
	button.setTheme(if canPay then "cash" else "gray")
	button.setWaiting(status.isBuying)
	Pulse.toggle(parts.pulse, parts.buttonScale, canPay and not status.isBuying)
end

-- Builds it in `parent`, with `size`, owned by `trove`; its button calls `onPress`.
function BiomeHero.new(
	parent: Instance,
	size: UDim2,
	onPress: () -> (),
	trove: Packages.Trove
): Handle
	local card = PanelCards.new(parent, "Hero", size, COLORS.IconTile)
	local face = card.face
	local picture, portrait = buildPicture(face)
	local words = Layers.frame("Words", face)
	words.Position = UDim2.new(HERO.Picture, 2 * HERO.Inner, 0, HERO.Inner)
	words.Size = UDim2.new(1 - HERO.Picture, -3 * HERO.Inner, 1, -2 * HERO.Inner)
	words.ZIndex = Layers.Z.Text
	local name, obstacles, bar = buildWords(words, trove)
	local scale, button, open = buildAction(words, onPress, trove)
	local parts: Parts = {
		paint = card.paint,
		portrait = portrait,
		lock = buildBadge(picture, "Lock", trove),
		check = buildBadge(picture, "Check", trove),
		name = name,
		obstacles = obstacles,
		bar = bar,
		button = button,
		buttonScale = scale,
		open = open,
		pulse = {},
	}
	trove:Add(function()
		Pulse.toggle(parts.pulse, scale, false)
	end)
	return table.freeze({
		face = face,
		celebrate = PanelMoves.celebration(face, { picture, open }, trove),
		shake = PanelMoves.shaker(face, trove),
		update = function(status: Status)
			update(parts, status)
		end,
	})
end

return BiomeHero
