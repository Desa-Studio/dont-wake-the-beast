--!strict
-- ShopRows: what the list of the shop panel is made of: the ribbon that names a group, with a note
-- at its right, and one row per thing on sale: its picture with rays turning behind the icon, its
-- name, what it does and the button that buys it. A check over the picture marks what the player
-- has, a padlock what they cannot use yet. SpeedRow builds the row of the Speed ladder on it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Assets = require(script.Parent.Parent.Assets)
local Motion = require(script.Parent.Parent.Motion)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Button = require(script.Parent.Parent.Primitives.Button)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)

local COLORS = Theme.Colors
local SIZES = Theme.Sizes
local TIMING = Theme.Motion
local GAP = Theme.Panels.Gap
local ROW = Theme.Shop.Row
local RIBBON = Theme.Shop.Ribbon
local CENTER = Vector2.new(0.5, 0.5)
local LEFT = ROW.Picture + 3 * GAP

-- What a row offers: nothing to press ("off"), a purchase Roblox has to confirm, what the player has,
-- what needs something they lack, a pretend purchase of a trial server, or a real one.
export type Look = "off" | "confirming" | "owned" | "locked" | "test" | "sale"

export type Offer = {
	read look: Look,
	read text: string,
	-- What the player has to know now, under what the row does.
	note: string?,
	-- Whether the server still has to answer the press: the button is off and keeps the focus.
	read waiting: boolean?,
	-- The step to buy now, which pulses.
	read calls: boolean?,
}

export type Props = {
	read key: string,
	read name: string,
	read effect: string,
	-- Whether the effect is as large as the name: how many coins a pack pays.
	read loud: boolean,
	-- A key of Assets.Icons.
	read icon: string,
	-- A key of Theme.Shop.Scenes.
	read group: string,
	read order: number,
	-- How much taller the card is than a row, for what its builder puts at the bottom; 0 when absent.
	read foot: number?,
	read onBuy: () -> (),
}

export type Handle = {
	read card: Frame,
	read update: (offer: Offer) -> (),
	read setName: (text: string) -> (),
	read setEffect: (text: string) -> (),
	-- Shows another icon, a key of Assets.Icons.
	read setIcon: (name: string) -> (),
	-- Has the picture spring, as when the player gets what the row sells.
	read pop: () -> (),
}

-- What `update` changes in the picture of a row.
type Picture = {
	shade: Frame,
	lock: Frame,
	check: Frame,
	setIcon: (name: string) -> (),
	pop: () -> (),
}

local ShopRows = {}

-- The ribbon of `group` in `list`, with its name and, at its right, a note; returns what writes the
-- note, which is empty at first.
function ShopRows.ribbon(
	list: Instance,
	group: string,
	order: number,
	trove: Packages.Trove
): (text: string) -> ()
	local ribbon: Frame = trove:Add(Layers.frame(`{group}Ribbon`, nil))
	ribbon.LayoutOrder = order
	ribbon.Size = UDim2.new(1, 0, 0, RIBBON.Height)
	Layers.corner(ribbon, RIBBON.Corner)
	Layers.paint(ribbon, Theme.Shop.Scenes[group])
	Layers.stroke(ribbon, COLORS.StrokeDark, SIZES.Outline)
	Layers.studs(ribbon, true)
	for _, shine in SIZES.HeaderFace.Shines do
		Layers.shine(ribbon, shine, COLORS.White)
	end
	Layers.line(ribbon, SIZES.Outline, COLORS.White, SIZES.Bevel.Fade)
	local name = Copy.Panels.Shop.Groups[group]
	local title = Label.new(ribbon, { text = name, size = "body", align = "left" })
	local note = Label.new(ribbon, { text = "", size = "small", align = "right" })
	for index, label in { title, note } do
		Layers.own(trove, label)
		local share = if index == 1 then 1 - RIBBON.Note else RIBBON.Note
		label.instance.AnchorPoint = Vector2.new(index - 1, 0.5)
		label.instance.Position =
			UDim2.new(index - 1, if index == 1 then RIBBON.Padding else -RIBBON.Padding, 0.5, 0)
		label.instance.Size = UDim2.new(share, -RIBBON.Padding, 0, SIZES.Text.body.Height)
		label.instance.ZIndex = Layers.Z.Text
	end
	ribbon.Parent = list
	return note.setText
end

-- The card of a row: dark glass with studs and a light inner line, like those of the other panels.
-- Returns it with what holds the row: the card itself or, over a foot, the top of it.
local function buildCard(list: Instance, props: Props, trove: Packages.Trove): (Frame, Frame)
	local card: Frame = trove:Add(Layers.frame(`{props.key}Row`, nil))
	card.LayoutOrder = props.order
	card.Size = UDim2.new(1, 0, 0, ROW.Height + (props.foot or 0))
	card.BackgroundTransparency = SIZES.Slot.Fade
	card.BackgroundColor3 = COLORS.Slot
	Layers.corner(card, SIZES.Window.Corner)
	Layers.stroke(card, COLORS.SlotStroke, SIZES.Outline)
	Layers.studs(card, true)
	Layers.line(card, SIZES.Outline, COLORS.SlotLine, SIZES.Slot.LineFade)
	card.Parent = list
	if props.foot == nil then
		return card, card
	end
	local top = Layers.frame("Top", card)
	top.Size = UDim2.new(1, 0, 0, ROW.Height)
	top.ZIndex = Layers.Z.Text
	return card, top
end

-- Rays that turn behind the icon of `picture`, inside its edges.
local function buildRays(picture: Frame, trove: Packages.Trove)
	local clip = Layers.frame("Rays", picture)
	clip.ClipsDescendants = true
	local rays = Instance.new("ImageLabel")
	rays.Name = "Sunburst"
	rays.BackgroundTransparency = 1
	rays.Image = Assets.Textures.Sunburst
	rays.ImageTransparency = ROW.RaysFade
	rays.AnchorPoint = CENTER
	rays.Position = UDim2.fromScale(0.5, 0.5)
	rays.Size = UDim2.fromScale(ROW.Rays, ROW.Rays)
	rays.Parent = clip
	local stopSpin = Motion.spin(rays)
	trove:Add(function()
		stopSpin()
	end)
end

-- The icon `name` as a badge over the corner of `picture`, hidden until it applies.
local function buildBadge(picture: Frame, name: string, trove: Packages.Trove): Frame
	local badge = Icon.new(picture, { name = name, size = ROW.Badge })
	Layers.own(trove, badge)
	badge.instance.Name = `{name}Badge`
	badge.instance.AnchorPoint = CENTER
	badge.instance.Position = UDim2.new(1, -GAP / 2, 1, -GAP / 2)
	badge.instance.ZIndex = Layers.Z.Sticker
	badge.instance.Visible = false
	return badge.instance
end

-- Puts the icon `name` in the middle of `picture`, owned by `trove`.
local function buildIcon(picture: Frame, name: string, trove: Packages.Trove)
	local icon = Icon.new(picture, { name = name, size = ROW.Icon })
	Layers.own(trove, icon)
	icon.instance.AnchorPoint = CENTER
	icon.instance.Position = UDim2.fromScale(0.5, 0.5)
	icon.instance.Rotation = SIZES.WindowIcon.Tilt / 2
	icon.instance.ZIndex = Layers.Z.Line
end

-- The picture at the left of the card: the colors of its group under studs, rays and the icon.
local function buildPicture(card: Frame, props: Props, trove: Packages.Trove): Picture
	local picture = Layers.frame("Picture", card)
	-- Placed by its center, around which it springs when the player gets what the row sells.
	picture.AnchorPoint = CENTER
	picture.Position = UDim2.new(0, GAP * 1.5 + ROW.Picture / 2, 0.5, 0)
	picture.Size = UDim2.fromOffset(ROW.Picture, ROW.Picture)
	Layers.corner(picture, SIZES.Bar.Corner)
	Layers.paint(picture, Theme.Shop.Scenes[props.group])
	Layers.stroke(picture, COLORS.StrokeDark, SIZES.Slot.Stroke)
	Layers.studs(picture, true)
	buildRays(picture, trove)
	Layers.line(picture, SIZES.Slot.Inset / 2, COLORS.White, SIZES.Bevel.Fade)
	local shown, iconTrove = props.icon, trove:Extend()
	buildIcon(picture, shown, iconTrove)
	local shade = Layers.frame("Shade", picture)
	shade.BackgroundTransparency = ROW.Shade
	shade.BackgroundColor3 = COLORS.Black
	shade.ZIndex = Layers.Z.Shadow
	shade.Visible = false
	Layers.corner(shade, SIZES.Bar.Corner)
	local pop = Instance.new("UIScale")
	pop.Parent = picture
	local popIn: Tween = trove:Add(TweenService:Create(pop, TIMING.ToastIn, { Scale = 1 }))
	return {
		shade = shade,
		lock = buildBadge(picture, "Lock", trove),
		check = buildBadge(picture, "Check", trove),
		setIcon = function(name: string)
			if name ~= shown then
				shown = name
				iconTrove:Clean()
				buildIcon(picture, name, iconTrove)
			end
		end,
		pop = function()
			pop.Scale = TIMING.Toast.InScale
			popIn:Play()
		end,
	}
end

-- What writes the words of a row that change.
type Words = {
	setName: (text: string) -> (),
	setEffect: (text: string) -> (),
	setNote: (text: string?) -> (),
}

-- The name over what it does, in the middle of the card, and a note under both, for which they come
-- closer while there is one: the row keeps its height, so nothing moves under a finger.
local function buildWords(card: Frame, props: Props, trove: Packages.Trove): Words
	local size: Label.Size = if props.loud then "body" else "small"
	local name = Label.new(card, { text = props.name, size = "body", align = "left" })
	local effect = Label.new(card, { text = props.effect, size = size, align = "left" })
	local note = Label.new(card, { text = "", size = "small", align = "left", fill = ROW.Note })
	note.instance.Name = "Note"
	for _, label in { name, effect, note } do
		Layers.own(trove, label)
	end
	-- How high each line is without a note and with one.
	local lines: { { label: Label.Handle, alone: number, noted: number } } = {
		{ label = name, alone = SIZES.Text.body.Height, noted = ROW.Packed.Body },
		{
			label = effect,
			alone = SIZES.Text[size].Height,
			noted = if props.loud then ROW.Packed.Body else ROW.Packed.Small,
		},
		{ label = note, alone = 0, noted = ROW.Packed.Small },
	}
	local function arrange(isNoted: boolean)
		local heights, total = {}, 0
		for index, line in lines do
			heights[index] = if isNoted then line.noted else line.alone
			total += heights[index]
		end
		local top = -total / 2
		for index, line in lines do
			line.label.instance.Position = UDim2.new(0, LEFT, 0.5, top)
			line.label.instance.Size =
				UDim2.new(1, -(LEFT + ROW.Button.X + 4 * GAP), 0, heights[index])
			top += heights[index]
		end
		note.instance.Visible = isNoted
	end
	arrange(false)
	return {
		setName = name.setText,
		setEffect = effect.setText,
		setNote = function(text: string?)
			note.setText(text or "")
			arrange(text ~= nil)
		end,
	}
end

-- A button that fills `holder` and buys what the row sells.
local function buildButton(
	holder: Frame,
	props: Props,
	style: {
		read name: string,
		read theme: string,
		read style: Theme.ButtonStyle,
	},
	trove: Packages.Trove
): Button.Handle
	local button = Button.new(
		holder,
		{ text = "", theme = style.theme, style = style.style, onActivated = props.onBuy }
	)
	Layers.own(trove, button)
	button.instance.Name = style.name
	button.instance.Size = UDim2.fromScale(1, 1)
	return button
end

-- The place at the right of the card, which pulses as one, and what writes an offer in it: the
-- button that buys or, for a pretend purchase, one of another shape and color, made when the first
-- one comes, so that nobody takes it for a price.
local function buildAction(card: Frame, props: Props, trove: Packages.Trove): (offer: Offer) -> ()
	local holder = Layers.frame("Action", card)
	holder.AnchorPoint = CENTER
	-- Far enough from the edge to pulse and grow under the pointer inside the card.
	holder.Position = UDim2.new(1, -GAP * 2 - ROW.Button.X / 2, 0.5, 0)
	holder.Size = UDim2.fromOffset(ROW.Button.X, ROW.Button.Y)
	local scale = Instance.new("UIScale")
	scale.Parent = holder
	local pulse: Pulse.Holder = {}
	trove:Add(function()
		Pulse.toggle(pulse, scale, false)
	end)
	local buy =
		buildButton(holder, props, { name = "BuyButton", theme = "gray", style = "Glossy" }, trove)
	local test: Button.Handle? = nil
	return function(offer: Offer)
		local pretend, waiting = offer.look == "test", offer.waiting == true
		if pretend and test == nil then
			test = buildButton(
				holder,
				props,
				{ name = "TestButton", theme = "yellow", style = "Chunky" },
				trove
			)
		end
		if test then
			test.setText(offer.text)
			test.setTheme(if waiting then "gray" else "yellow")
			test.setWaiting(waiting)
			test.instance.Visible = pretend
			test.setDisabled(not pretend)
		end
		buy.instance.Visible = not pretend
		buy.setText(offer.text)
		buy.setTheme(if offer.look == "sale" and not waiting then "robux" else "gray")
		buy.setWaiting(waiting)
		-- As an upgrade at its top level: a dull green looked like a purchase that does not work.
		buy.setIcon(if offer.look == "owned" then "Check" else nil)
		buy.setDisabled(offer.look ~= "sale")
		Pulse.toggle(pulse, scale, offer.calls == true)
	end
end

-- Builds the row in `list`, owned by `trove`, and returns its handle.
function ShopRows.new(list: Instance, props: Props, trove: Packages.Trove): Handle
	local card, top = buildCard(list, props, trove)
	local picture = buildPicture(top, props, trove)
	local words = buildWords(top, props, trove)
	local offerAt = buildAction(top, props, trove)
	local last: Look? = nil
	return table.freeze({
		card = card,
		setName = words.setName,
		setEffect = words.setEffect,
		setIcon = picture.setIcon,
		pop = picture.pop,
		update = function(offer: Offer)
			local owned, locked = offer.look == "owned", offer.look == "locked"
			picture.shade.Visible, picture.lock.Visible = locked, locked
			picture.check.Visible = owned
			words.setNote(offer.note)
			offerAt(offer)
			-- What was on sale, or paid, and is now the player's springs.
			if owned and (last == "sale" or last == "test" or last == "confirming") then
				picture.pop()
			end
			last = offer.look
		end,
	})
end

return ShopRows
