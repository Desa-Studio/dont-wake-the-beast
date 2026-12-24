--!strict
-- PenCard: one beast on a large card in the color of its rarity: its species and its mutation, the beast
-- asleep, what it makes, the button that has it follow the player and the one that sells it, with the
-- stickers of its size, its mutation and of the one that arrives. And the card of the places that the next level of the Pen upgrade opens.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Button = require(script.Parent.Parent.Primitives.Button)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Tag = require(script.Parent.Parent.Primitives.Tag)
local Theme = require(script.Parent.Parent.Theme)
local ThemeWindows = require(script.Parent.Parent.ThemeWindows)
local PanelCards = require(script.Parent.PanelCards)
local PanelDrawing = require(script.Parent.PanelDrawing)
local PanelMoves = require(script.Parent.PanelMoves)
local PanelWindow = require(script.Parent.PanelWindow)

type PenEntry = Economy.PenEntry

local CARD = ThemeWindows.Beast
local COLORS = Theme.Colors
local SMALL = Theme.Sizes.Text.small.Height
local CENTER = Vector2.new(0.5, 0.5)
local SIZE = UDim2.new(0, CARD.Width, 1, 0)
local INNER = UDim2.new(1, -2 * CARD.Padding, 0, CARD.Button)
local TEXTS = Copy.Panels.Pen
local FOLLOWS = Copy.Companions
-- What a card with the two buttons has more under what the beast makes.
local ROW = CARD.Button + CARD.Padding
-- The focus of a window goes to a sale: the other button of every card comes after all of them.
local FOLLOW_ORDER = 40
-- After any beast, and before the X of the window for the focus.
local LAST = Theme.Sizes.WindowClose.Order - 1

-- Whether the beast of a card follows the player, or was asked to and waits for the server.
export type FollowState = "ready" | "waiting" | "following"

export type Handle = {
	read entry: PenEntry,
	read place: Frame,
	-- Draws the beast, or forgets its drawing: one out of sight costs nothing.
	read setSeen: (seen: boolean) -> (),
	-- Turns its beast a little more.
	read sway: (step: number) -> (),
	-- Where it goes on the shelf: 0 before the beasts of the pen.
	read setOrder: (order: number) -> (),
	read setSale: (state: PanelWindow.SaleState) -> (),
	read setFollow: (state: FollowState) -> (),
	read shake: () -> (),
	read destroy: () -> (),
}

export type Props = {
	read entry: PenEntry,
	-- Whether it is the one that arrives, which wears a sticker.
	read isNew: boolean,
	read beastView: ClientContext.BeastViewController,
	read onSell: () -> (),
	-- Has the beast follow the player; a card without it has no such button.
	read onFollow: (() -> ())?,
}

local PenCard = {}

-- The species of `entry` and, under it, its mutation in its color. Its size is on a sticker.
local function buildNames(face: Frame, entry: PenEntry, trove: Packages.Trove)
	local name = Label.new(face, { text = BeastRegistry.get(entry.species).name, size = "body" })
	Layers.own(trove, name)
	name.instance.Name = "Species"
	name.instance.Position = UDim2.fromOffset(CARD.Padding, CARD.Padding / 2)
	name.instance.Size = UDim2.new(1, -2 * CARD.Padding, 0, CARD.Title)
	name.instance.ZIndex = Layers.Z.Text
	local mutation = entry.mutation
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

-- The stickers of `props` around the beast: its size at the left, its mutation at the right and, on the
-- corner of the card, that it is the one that arrives.
local function buildStickers(face: Frame, area: Frame, props: Props, trove: Packages.Trove)
	local size = PanelWindow.tagOf(props.entry)
	if size then
		local tag = Tag.new(area, size)
		Layers.own(trove, tag)
		tag.instance.AnchorPoint = CENTER
		tag.instance.Position = UDim2.new(0, 38, 1, -(CARD.Rate / 2 + 24))
	end
	local corner = Layers.frame("Corner", area)
	corner.AnchorPoint = Vector2.new(1, 1)
	corner.Position = UDim2.new(1, -2 * CARD.Padding, 1, -CARD.Rate)
	corner.Size = UDim2.fromOffset(CARD.Gem, CARD.Gem)
	corner.ZIndex = Layers.Z.Sticker
	PanelWindow.markMutation(corner, props.entry, CARD.Gem, trove)
	if props.isNew then
		local new = Tag.new(face, { text = Copy.Panels.FullPen.New, colors = COLORS.Toasts.good })
		Layers.own(trove, new)
		new.instance.Name = "NewTag"
		new.instance.AnchorPoint = CENTER
		new.instance.Position = UDim2.fromOffset(34, CARD.Title + CARD.Padding + 12)
	end
end

-- What the beast makes, after a coin, on a pill over the buttons, which take `under` px.
local function buildRate(face: Frame, entry: PenEntry, under: number, trove: Packages.Trove)
	local pill = PanelCards.pill(face, "Rate")
	pill.AnchorPoint = Vector2.new(0.5, 1)
	pill.Position = UDim2.new(0.5, 0, 1, -(under + 2 * CARD.Padding))
	pill.Size = UDim2.fromOffset(CARD.RateWidth, CARD.Rate)
	local coin = Icon.new(pill, { name = "Coin", size = CARD.Rate })
	Layers.own(trove, coin)
	coin.instance.ZIndex = Layers.Z.Icon
	local text = PanelWindow.rateOf(entry)
	local label = Label.new(pill, { text = text, size = "body", fill = COLORS.Notes.good })
	Layers.own(trove, label)
	label.instance.Position = UDim2.fromOffset(CARD.Rate, 1)
	label.instance.Size = UDim2.new(1, -(CARD.Rate + CARD.Padding / 2), 1, -2)
end

-- The button at the foot of `face`, or `over` px over it, in a holder that pulses with it.
local function buildButton(
	face: Frame,
	props: {
		read name: string,
		read theme: string,
		read style: Theme.ButtonStyle?,
		read over: number?,
		read onPress: () -> (),
	},
	trove: Packages.Trove
): (UIScale, Button.Handle)
	local holder = Layers.frame("ButtonHolder", face)
	holder.AnchorPoint = CENTER
	holder.Position = UDim2.new(0.5, 0, 1, -(CARD.Padding + CARD.Button / 2 + (props.over or 0)))
	holder.Size = INNER
	holder.ZIndex = Layers.Z.Text
	local scale = Instance.new("UIScale")
	scale.Parent = holder
	local button = Button.new(holder, {
		text = "",
		theme = props.theme,
		style = props.style or "Glossy",
		onActivated = props.onPress,
	})
	Layers.own(trove, button)
	button.instance.Name = props.name
	button.instance.Size = UDim2.fromScale(1, 1)
	-- The window of the full pen opens for who is still walking, and the engine moves the focus with what
	-- they walk with, W or the stick: the cards are in a row, so up and down lead nowhere.
	button.instance.NextSelectionUp, button.instance.NextSelectionDown =
		button.instance, button.instance
	return scale, button
end

-- The button over `sell` that has the beast follow the player, which calls `onFollow`; returns what writes
-- it. Up and down go from one to the other.
local function buildFollow(
	face: Frame,
	sell: Button.Handle,
	onFollow: () -> (),
	trove: Packages.Trove
): (Button.Handle, (state: FollowState) -> ())
	local _, button = buildButton(face, {
		name = "FollowButton",
		theme = "blue",
		style = "Small",
		over = ROW,
		onPress = onFollow,
	}, trove)
	button.instance.NextSelectionDown, sell.instance.NextSelectionUp =
		sell.instance, button.instance
	local function set(state: FollowState)
		button.setTheme(if state == "following" then "green" else "blue")
		button.setIcon(if state == "following" then "Check" else "Paw")
		button.setText(
			if state == "following"
				then FOLLOWS.Following
				elseif state == "waiting" then FOLLOWS.Waiting
				else FOLLOWS.Follow
		)
		button.setWaiting(state == "waiting")
	end
	set("ready")
	return button, set
end

-- The room of the beast, between the names and what it makes, over the buttons, which take `under` px.
local function buildArea(face: Frame, name: string, under: number): Frame
	local top, bottom = CARD.Title, under + CARD.Rate / 2 + 2 * CARD.Padding
	local area = Layers.frame(name, face)
	area.Position = UDim2.fromOffset(0, top)
	area.Size = UDim2.new(1, 0, 1, -(top + bottom))
	area.ZIndex = Layers.Z.Line
	return area
end

-- The beast of `entry` in `area`; returns what draws it or forgets it and what turns it.
local function buildDrawing(
	area: Frame,
	entry: PenEntry,
	beastView: ClientContext.BeastViewController,
	trove: Packages.Trove
): ((seen: boolean) -> (), (step: number) -> ())
	local drawing = PanelDrawing.new(area, CARD.From, trove)
	-- Whether the beast is drawn, and whether as its creature: the meshes may come later.
	local isSeen, isCreature = false, false
	return function(seen: boolean)
		local isReady = seen and beastView.isCreature(entry.species)
		if seen == isSeen and isReady == isCreature then
			return
		end
		isSeen, isCreature = seen, isReady
		drawing.show(if seen
			then beastView.buildDrawing({
				name = entry.species,
				species = entry.species,
				mutation = entry.mutation,
			})
			else nil)
	end,
		drawing.sway
end

-- The card of `props.entry` in `shelf`, without a place in it yet; its button calls `props.onSell`.
function PenCard.new(shelf: Instance, props: Props): Handle
	local trove = Trove.new()
	local entry, beastView = props.entry, props.beastView
	local rarity = Theme.Rarities[BeastRegistry.get(entry.species).rarity]
	local card = PanelCards.new(shelf, "Beast", SIZE, rarity.Face)
	trove:Add(card.place)
	local face = card.face
	buildNames(face, entry, trove)
	local onFollow = props.onFollow
	local under = CARD.Button + (if onFollow then ROW else 0)
	local area = buildArea(face, "Beast", under)
	local setSeen, sway = buildDrawing(area, entry, beastView, trove)
	buildStickers(face, area, props, trove)
	buildRate(face, entry, under, trove)
	local scale, sell =
		buildButton(face, { name = "SellButton", theme = "cash", onPress = props.onSell }, trove)
	local follow: Button.Handle?, setFollow: ((state: FollowState) -> ())? = nil, nil
	if onFollow then
		follow, setFollow = buildFollow(face, sell, onFollow, trove)
	end
	local pulse: Pulse.Holder = {}
	return table.freeze({
		entry = entry,
		place = card.place,
		setSeen = setSeen,
		sway = sway,
		setOrder = function(order: number)
			card.place.LayoutOrder, sell.instance.SelectionOrder = order, order
			if follow then
				follow.instance.SelectionOrder = FOLLOW_ORDER + order
			end
		end,
		setSale = function(state: PanelWindow.SaleState)
			PanelWindow.showSale(sell, entry, state)
			Pulse.toggle(pulse, scale, state == "confirm")
		end,
		setFollow = function(state: FollowState)
			if setFollow then
				setFollow(state)
			end
		end,
		shake = PanelMoves.shaker(face, trove),
		destroy = function()
			Pulse.toggle(pulse, scale, false)
			trove:Destroy()
		end,
	})
end

-- The places that `level` of the Pen upgrade opens, at the end of `shelf` and owned by `trove`; its button
-- calls `onPicked`.
function PenCard.locked(shelf: Instance, level: number, onPicked: () -> (), trove: Packages.Trove)
	local card = PanelCards.new(shelf, "LockedPlace", SIZE, CARD.Locked)
	trove:Add(card.place)
	card.place.LayoutOrder = LAST
	local face = card.face
	local spaces = string.format(TEXTS.LockedSpaces, Upgrades.Pen.Step)
	local title = Label.new(face, { text = spaces, size = "body", fill = COLORS.Notes.good })
	Layers.own(trove, title)
	title.instance.Position = UDim2.fromOffset(0, CARD.Padding / 2)
	title.instance.ZIndex = Layers.Z.Text
	local lock = Icon.new(buildArea(face, "Room", CARD.Button), { name = "Lock", size = CARD.Lock })
	Layers.own(trove, lock)
	lock.instance.AnchorPoint = CENTER
	lock.instance.Position = UDim2.fromScale(0.5, 0.5)
	lock.instance.Rotation = Theme.Sizes.WindowIcon.Tilt
	local note = Label.new(face, { text = string.format(TEXTS.Locked, level), size = "small" })
	Layers.own(trove, note)
	note.instance.AnchorPoint = Vector2.new(0, 1)
	note.instance.Position = UDim2.new(0, 0, 1, -(CARD.Button + 2 * CARD.Padding))
	note.instance.Size = UDim2.new(1, 0, 0, SMALL)
	note.instance.ZIndex = Layers.Z.Text
	local _, button =
		buildButton(face, { name = "LockedButton", theme = "gray", onPress = onPicked }, trove)
	button.setText(TEXTS.Upgrade)
	button.instance.SelectionOrder = LAST
end

return PenCard
