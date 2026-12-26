--!strict
-- PenFoot: what is at the foot of the card of a beast of the pen (PenCard). Of one that is up: the button that
-- sells it and, over it, the one that has it follow the player and the one that puts it in the Dream Bed (spec 010,
-- P). Of the one that sleeps there: how long is left and the button that wakes it up before its time.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Button = require(script.Parent.Parent.Primitives.Button)
local Finger = require(script.Parent.Parent.Primitives.Finger)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local ThemeWindows = require(script.Parent.Parent.ThemeWindows)
local PanelCards = require(script.Parent.PanelCards)
local PanelWindow = require(script.Parent.PanelWindow)

type PenEntry = Economy.PenEntry

local CARD = ThemeWindows.Beast
local DREAM = CARD.Dream
local CENTER = Vector2.new(0.5, 0.5)
local FOLLOWS, DREAMS = Copy.Companions, Copy.Dreams
-- What a card with something over its first button has more under what the beast makes.
local ROW = CARD.Button + CARD.Padding
-- The focus of a window goes to a sale: the other buttons of every card come after all of them. Each kind has
-- the 30 places of the biggest pen, and all of them come before the X, which no focus stops on.
local FOLLOW_ORDER, GROW_ORDER = 30, 60

-- Whether the beast of a card follows the player, or was asked to and waits for the server.
export type FollowState = "ready" | "waiting" | "following"

-- Whether the beast can go to bed, calls the player to try it, waits for the server to, or finds the bed taken or
-- closed.
export type GrowState = Economy.BedState | "calling" | "waiting"

export type Props = {
	read entry: PenEntry,
	-- The button of the foot: it sells the beast or, of one that sleeps, wakes it up. Without it, one that
	-- sleeps has none.
	read onPress: (() -> ())?,
	-- Has the beast follow the player, and puts it in the bed; a card without them has no such buttons.
	read onFollow: (() -> ())?,
	read onGrow: (() -> ())?,
}

export type Foot = {
	-- How many px it takes.
	read under: number,
	read setOrder: (order: number) -> (),
	-- How the button of the foot is: at rest, after a first press, or waiting.
	read setSale: (state: PanelWindow.SaleState) -> (),
	read setFollow: (state: FollowState) -> (),
	read setGrow: (state: GrowState) -> (),
	-- How long the one that sleeps still sleeps, in seconds.
	read setLeft: (seconds: number) -> (),
	read destroy: () -> (),
}

-- What one half of a row is.
type Half = "Left" | "Right"

local PenFoot = {}

-- The button at the foot of `face`, or `over` px over it, all along it or on one `half`, in a holder that
-- pulses with it.
function PenFoot.button(
	face: Frame,
	props: {
		read name: string,
		read theme: string,
		read style: Theme.ButtonStyle?,
		read over: number?,
		read half: Half?,
		read onPress: () -> (),
	},
	trove: Packages.Trove
): (UIScale, Button.Handle)
	local holder = Layers.frame("ButtonHolder", face)
	holder.AnchorPoint = CENTER
	local y = -(CARD.Padding + CARD.Button / 2 + (props.over or 0))
	local wide = CARD.Width - 2 * CARD.Padding
	local side = 0
	if props.half then
		wide = (wide - DREAM.Gap) / 2
		side = (wide + DREAM.Gap) / 2 * (if props.half == "Left" then -1 else 1)
	end
	holder.Position = UDim2.new(0.5, side, 1, y)
	holder.Size = UDim2.fromOffset(wide, CARD.Button)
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
	if props.half then
		button.setTile(true, DREAM.Tile)
	end
	button.instance.Size = UDim2.fromScale(1, 1)
	-- The window of the full pen opens for who is still walking, and the engine moves the focus with what
	-- they walk with, W or the stick: the cards are in a row, so up and down lead nowhere.
	button.instance.NextSelectionUp, button.instance.NextSelectionDown =
		button.instance, button.instance
	return scale, button
end

-- The button over `sell` that has the beast follow the player, which calls `onFollow`, on one `half` of the row
-- when it is not alone; returns what writes it. Up and down go from one to the other.
local function buildFollow(
	face: Frame,
	sell: Button.Handle,
	onFollow: () -> (),
	half: Half?,
	trove: Packages.Trove
): (Button.Handle, (state: FollowState) -> ())
	local _, button = PenFoot.button(face, {
		name = "FollowButton",
		theme = "blue",
		style = "Small",
		over = ROW,
		half = half,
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

-- The same for the button that puts the beast in the Dream Bed, at the right of `follow`, which pulses
-- while it calls, with a finger that taps it.
local function buildGrow(
	face: Frame,
	sell: Button.Handle,
	follow: Button.Handle?,
	onGrow: () -> (),
	trove: Packages.Trove
): (Button.Handle, (state: GrowState) -> ())
	local pulse, pointing, isCalling = {} :: Pulse.Holder, trove:Extend(), false
	local scale, button = PenFoot.button(face, {
		name = "GrowButton",
		theme = DREAM.Theme,
		style = "Small",
		over = ROW,
		half = if follow then "Right" else nil,
		onPress = onGrow,
	}, trove)
	button.instance.NextSelectionDown = sell.instance
	button.setIcon("Sleep")
	local function set(state: GrowState)
		-- One that finds the bed taken or closed can still be pressed: the server says why not.
		button.setTheme(if state == "taken" or state == "closed" then "gray" else DREAM.Theme)
		button.setText(
			if state == "waiting"
				then DREAMS.Going
				elseif state == "closed" then DREAMS.Closed
				else DREAMS.Grow
		)
		button.setWaiting(state == "waiting")
		Pulse.toggle(pulse, scale, state == "calling", Pulse.Turns.Window)
		if (state == "calling") ~= isCalling then
			isCalling = state == "calling"
			pointing:Clean()
			if isCalling then
				Finger.tap(button, pointing)
			end
		end
	end
	set("ready")
	trove:Add(function()
		Pulse.toggle(pulse, scale, false)
	end)
	return button, set
end

local function nothing() end

-- The button that sells the beast of `props`, on `face`; what says how its sale is and what has it not for sale while
-- the finger points at the beast, whose bed is over it: a child who missed the one would press the other.
local function buildSale(
	face: Frame,
	props: Props,
	trove: Packages.Trove
): (Button.Handle, (state: PanelWindow.SaleState) -> (), (
	pointed: boolean
) -> ())
	local pulse = {} :: Pulse.Holder
	local scale, button = PenFoot.button(face, {
		name = "SellButton",
		theme = "cash",
		onPress = props.onPress or nothing,
	}, trove)
	local sale, isPointed = "ready" :: PanelWindow.SaleState, false
	local function draw()
		local state: PanelWindow.SaleState = if isPointed then "off" else sale
		PanelWindow.showSale(button, props.entry, state)
		Pulse.toggle(pulse, scale, state == "confirm")
	end
	trove:Add(function()
		Pulse.toggle(pulse, scale, false)
	end)
	return button,
		function(state: PanelWindow.SaleState)
			sale = state
			draw()
		end,
		function(pointed: boolean)
			isPointed = pointed
			draw()
		end
end

-- The foot of a beast that is up, on `face`.
function PenFoot.awake(face: Frame, props: Props, trove: Packages.Trove): Foot
	local onFollow, onGrow = props.onFollow, props.onGrow
	local sell, setSale, setPointed = buildSale(face, props, trove)
	local follow: Button.Handle?, grow: Button.Handle? = nil, nil
	local setFollow: (state: FollowState) -> (), setGrow: (state: GrowState) -> () =
		nothing, nothing
	if onFollow then
		follow, setFollow = buildFollow(face, sell, onFollow, if onGrow then "Left" else nil, trove)
	end
	if onGrow then
		grow, setGrow = buildGrow(face, sell, follow, onGrow, trove)
	end
	local at, isPointed = 0, false
	local function order()
		sell.instance.SelectionOrder = at
		if follow then
			follow.instance.SelectionOrder = FOLLOW_ORDER + at
		end
		if grow then
			grow.instance.SelectionOrder = if isPointed then at else GROW_ORDER + at
		end
	end
	return table.freeze({
		under = CARD.Button + (if follow or grow then ROW else 0),
		setOrder = function(place: number)
			at = place
			order()
		end,
		setSale = setSale,
		setFollow = setFollow,
		setGrow = function(state: GrowState)
			setGrow(state)
			if (state == "calling") ~= isPointed then
				isPointed = state == "calling"
				setPointed(isPointed)
				order()
			end
		end,
		setLeft = nothing,
		destroy = nothing,
	})
end

-- How long is left, under what it is for, on a pill of the night `over` px over the foot of `face`. Returns what
-- writes it.
local function buildLeft(face: Frame, over: number, trove: Packages.Trove): (seconds: number) -> ()
	local pill = PanelCards.pill(face, "Left")
	pill.AnchorPoint = Vector2.new(0.5, 1)
	pill.Position = UDim2.new(0.5, 0, 1, -(CARD.Padding + over))
	pill.Size = UDim2.new(1, -2 * CARD.Padding, 0, CARD.Button)
	pill.BackgroundTransparency = 0
	pill.BackgroundColor3 = Color3.new(1, 1, 1)
	Layers.paint(pill, DREAM.Night)
	local icon = Icon.new(pill, { name = "Sleep", size = DREAM.Icon })
	Layers.own(trove, icon)
	icon.instance.AnchorPoint = CENTER
	icon.instance.Position = UDim2.new(0, DREAM.Icon / 2 + 2, 0.5, 0)
	icon.instance.Rotation = Theme.Sizes.WindowIcon.Tilt
	icon.instance.ZIndex = Layers.Z.Icon
	local function line(text: string, size: Label.Size, y: number, height: number): Label.Handle
		local label = Label.new(pill, { text = text, size = size })
		Layers.own(trove, label)
		label.instance.Position = UDim2.fromOffset(DREAM.Icon, y)
		label.instance.Size = UDim2.new(1, -(DREAM.Icon + CARD.Padding / 2), 0, height)
		label.instance.ZIndex = Layers.Z.Text
		return label
	end
	line(DREAMS.Bigger, "small", 4, DREAM.Title)
	local left = line("", "body", 4 + DREAM.Title, DREAM.Clock)
	return function(seconds: number)
		left.setText(Format.wait(seconds))
	end
end

-- The foot of a beast that sleeps in the Dream Bed, on `face`.
function PenFoot.asleep(face: Frame, props: Props, trove: Packages.Trove): Foot
	local onWake, pulse = props.onPress, {} :: Pulse.Holder
	local setLeft = buildLeft(face, if onWake then ROW else 0, trove)
	local scale: UIScale?, wake: Button.Handle? = nil, nil
	if onWake then
		scale, wake = PenFoot.button(
			face,
			{ name = "WakeButton", theme = "gray", style = "Small", onPress = onWake },
			trove
		)
	end
	return table.freeze({
		under = CARD.Button + (if wake then ROW else 0),
		setOrder = function(order: number)
			if wake then
				wake.instance.SelectionOrder = GROW_ORDER + order
			end
		end,
		setSale = function(state: PanelWindow.SaleState)
			if wake and scale then
				wake.setText(
					if state == "waiting"
						then DREAMS.Waking
						elseif state == "confirm" then DREAMS.Sure
						else DREAMS.Wake
				)
				wake.setTheme(if state == "confirm" then "red" else "gray")
				wake.setWaiting(state == "waiting")
				wake.setDisabled(state == "off")
				Pulse.toggle(pulse, scale, state == "confirm")
			end
		end,
		setFollow = nothing,
		setGrow = nothing,
		setLeft = setLeft,
		destroy = function()
			if scale then
				Pulse.toggle(pulse, scale, false)
			end
		end,
	})
end

return PenFoot
