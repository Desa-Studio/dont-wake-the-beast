--!strict
-- PanelWindow: what the panels of the pen share: a Window that opens and closes with
-- PanelControls, a scrolling list in its body, and how a beast of the pen is named and valued.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Sizes = require(ReplicatedStorage.Shared.Config.Copy.Sizes)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Button = require(script.Parent.Parent.Primitives.Button)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Tag = require(script.Parent.Parent.Primitives.Tag)
local Window = require(script.Parent.Parent.Primitives.Window)
local Theme = require(script.Parent.Parent.Theme)
local CollectionGem = require(script.Parent.CollectionGem)

type ClientContext = ClientContext.ClientContext

local PANELS = Theme.Panels
local SCROLL_BAR = PANELS.Padding / 2
-- What says that a number is a price.
local COIN = "Coin"

export type Props = {
	read title: string,
	-- A key of Theme.Colors.Headers.
	read header: string,
	-- A key of Assets.Icons.
	read icon: string,
	-- The panel of PanelControls the window shows.
	read panel: ClientContext.PanelName,
	-- The largest size the window takes, in reference px; Theme's when absent.
	read size: Vector2?,
}

local PanelWindow = {}

-- A window under `parent`, owned by `trove`, open while PanelControls has its panel open. Its
-- close button closes the panel.
function PanelWindow.new(
	parent: Instance,
	ctx: ClientContext,
	props: Props,
	trove: Packages.Trove
): Window.Handle
	local panels = ctx.PanelControls
	local window = Window.new(parent, {
		title = props.title,
		header = props.header,
		icon = props.icon,
		size = props.size,
		onClose = function()
			panels.close()
		end,
	})
	Layers.own(trove, window)
	local function follow(current: ClientContext.PanelName?)
		if current == props.panel then
			window.open()
		else
			window.close()
		end
	end
	trove:Connect(panels.Changed, follow)
	follow(panels.current())
	return window
end

-- A list that scrolls up and down inside `parent`, `inset` px from its edges (Gap when absent),
-- with what is put in it laid out by `layout` (a UIListLayout or a UIGridLayout, without a parent
-- yet).
function PanelWindow.scroller(
	parent: Instance,
	name: string,
	layout: UIGridStyleLayout,
	inset: number?
): ScrollingFrame
	local gap = inset or PANELS.Gap
	local list = Instance.new("ScrollingFrame")
	list.Name = name
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Size = UDim2.fromScale(1, 1)
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = SCROLL_BAR
	list.ScrollBarImageColor3 = Theme.Colors.Highlight
	list.SelectionGroup = true
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, gap)
	padding.PaddingBottom = UDim.new(0, gap)
	padding.PaddingLeft = UDim.new(0, gap)
	padding.PaddingRight = UDim.new(0, gap + SCROLL_BAR)
	padding.Parent = list
	list.Parent = parent
	return list
end

-- Dresses `panel` as a darker column of a window, with studs and a light inner line like a slot.
-- They cover the whole panel, so what it holds goes in a frame of its own: with a layout in
-- `panel` they would take a row each and push the content out of the window.
function PanelWindow.dress(panel: Frame)
	local sizes = Theme.Sizes
	panel.BackgroundTransparency = sizes.Slot.Fade
	panel.BackgroundColor3 = Theme.Colors.Slot
	Layers.corner(panel, sizes.Window.Corner)
	Layers.stroke(panel, Theme.Colors.SlotStroke, sizes.Slot.Stroke)
	Layers.studs(panel, true)
	Layers.line(panel, sizes.Slot.Inset / 2, Theme.Colors.SlotLine, sizes.Slot.LineFade)
end

-- A darker panel that covers `body`, the body of a window, for what goes over it.
function PanelWindow.glass(body: Frame): Frame
	local glass = Layers.frame("Glass", body)
	glass.Position = UDim2.fromOffset(PANELS.Gap, PANELS.Gap)
	glass.Size = UDim2.new(1, -2 * PANELS.Gap, 1, -2 * PANELS.Gap)
	PanelWindow.dress(glass)
	return glass
end

-- Dresses `panel` and returns the frame where its content goes, laid out by `layout` (without a
-- parent yet) inside `padding` px on the left.
function PanelWindow.column(panel: Frame, layout: UIListLayout, padding: number): Frame
	PanelWindow.dress(panel)
	local content = Layers.frame("Column", panel)
	content.Size = UDim2.fromScale(1, 1)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = content
	local space = Instance.new("UIPadding")
	space.PaddingTop = UDim.new(0, PANELS.Padding)
	space.PaddingLeft = UDim.new(0, padding)
	space.PaddingRight = UDim.new(0, PANELS.Gap)
	space.Parent = content
	return content
end

-- What the player calls a beast of the pen: its size, its mutation and its species: "Big Golden
-- Snorehorn".
function PanelWindow.nameOf(entry: Economy.PenEntry): string
	local name = BeastRegistry.get(entry.species).name
	if entry.mutation then
		name = `{entry.mutation} {name}`
	end
	return if entry.size then `{Sizes[entry.size].Name} {name}` else name
end

-- The sticker that says the size of a beast without its name being read, or nil for a normal one.
function PanelWindow.tagOf(entry: Economy.PenEntry): Tag.Props?
	local size = entry.size
	return if size then { text = Sizes[size].Tag, colors = Theme.Colors.SizeTags[size] } else nil
end

-- What a beast of the pen makes, as the panels write it: "16/s", "0.8/s", "12.5K/s".
function PanelWindow.rateOf(entry: Economy.PenEntry): string
	local rate = EconomyRules.beastRate(entry)
	-- Under 10 the tenths count; a long one would not fit in a card.
	return `{if rate < 10 then Format.rate(rate) else Format.short(rate)}/s`
end

-- How the button that sells a beast is: at rest, after the first press, while its sale waits for the
-- server, and while that of another one does.
export type SaleState = "ready" | "confirm" | "waiting" | "off"

-- Writes on `button` what selling `entry` pays, with the coin, as `state` asks.
function PanelWindow.showSale(button: Button.Handle, entry: Economy.PenEntry, state: SaleState)
	local value = Format.short(EconomyRules.sellValue(entry))
	local texts = Copy.Panels.Pen
	local isWaiting = state == "waiting"
	button.setIcon(if isWaiting then nil else COIN)
	button.setText(
		if isWaiting
			then texts.Selling
			else string.format(if state == "confirm" then texts.Sure else texts.Sell, value)
	)
	button.setTheme(if state == "confirm" then "red" else "cash")
	button.setWaiting(isWaiting)
	button.setDisabled(state == "off")
end

-- Puts the gem of the mutation of `entry`, if it has one, `size` px, on the top right corner of
-- `picture`.
function PanelWindow.markMutation(
	picture: GuiObject,
	entry: Economy.PenEntry,
	size: number,
	trove: Packages.Trove
)
	if entry.mutation then
		local gem = CollectionGem.new(picture, entry.mutation, size, trove)
		gem.setFound(true)
		gem.instance.AnchorPoint = Vector2.new(0.5, 0.5)
		gem.instance.Position = UDim2.fromScale(0.9, 0.12)
		gem.instance.ZIndex = Layers.Z.Sticker
	end
end

-- What a press at `now` does to a sale or a rebirth that asks for two: "ask" when none waits,
-- "confirm" when the one that waits until `limit` gets its second press, and "ignore" for the rest
-- of a double tap.
function PanelWindow.answer(now: number, limit: number?): "ask" | "confirm" | "ignore"
	if limit == nil or now >= limit then
		return "ask"
	end
	local pressedAt = limit - PANELS.ConfirmSeconds
	return if now - pressedAt < PANELS.DoubleTapSeconds then "ignore" else "confirm"
end

-- Returns what runs `act` for each press but the second one of a double tap, by `clock`: the server may
-- answer the first before it.
function PanelWindow.once<T...>(clock: () -> number, act: (T...) -> ()): (T...) -> ()
	local pressedAt = -math.huge
	return function(...: T...)
		local now = clock()
		if now - pressedAt >= PANELS.DoubleTapSeconds then
			pressedAt = now
			act(...)
		end
	end
end

-- Whether two entries are the same kind of beast: same species, mutation and size.
function PanelWindow.same(a: Economy.PenEntry?, b: Economy.PenEntry?): boolean
	return a ~= nil and b ~= nil and EconomyRules.sameEntry(a, b)
end

-- Takes out of `left` the first of what is drawn for a beast like `entry`, to go on with it at its new
-- place; nil when there is none.
function PanelWindow.takeAlike<T>(
	left: { T & { read entry: Economy.PenEntry } },
	entry: Economy.PenEntry
): T?
	for at, drawn in left do
		if EconomyRules.sameEntry(drawn.entry, entry) then
			return table.remove(left, at)
		end
	end
	return nil
end

return PanelWindow
