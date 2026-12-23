--!strict
-- PenPanel: the panel of the player's pen: a grid of its beasts, each with its name and what it
-- makes, and a column with the count and the sale of the chosen one. A sale asks for a second
-- press within ConfirmSeconds, while the button turns red and pulses.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Motion = require(script.Parent.Parent.Motion)
local ItemSlot = require(script.Parent.Parent.Primitives.ItemSlot)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local PanelWindow = require(script.Parent.PanelWindow)
local PenColumn = require(script.Parent.PenColumn)

type ClientContext = ClientContext.ClientContext
type PenEntry = Economy.PenEntry

local NAME = "PenPanel"
local TITLE = "My Pen"
local EMPTY_TEXT = "Your pen is empty. Bring a beast home!"
local BEAST_ICON = "Paw"
local PANELS = Theme.Panels
local SMALL = Theme.Sizes.Text.small.Height

-- One beast of the grid: built for one kind of beast at one place of the pen.
type Card = { entry: PenEntry, slot: ItemSlot.Handle, trove: Packages.Trove }

-- The beast the player chose, at its place in the pen, and until when a press confirms its sale.
type Choice = { index: number, entry: PenEntry, confirmUntil: number? }

-- What the panel shows and what it remembers between events.
type View = {
	economy: ClientContext.EconomyControlsController,
	clock: () -> number,
	grid: ScrollingFrame,
	empty: Label.Handle,
	column: PenColumn.Column,
	cards: { Card },
	chosen: Choice?,
	stopPulse: (() -> ())?,
}

local PenPanel = {}

-- The card of the beast `entry` at `index` of the pen, in `grid`; picking it calls `choose`.
local function buildCard(
	grid: Instance,
	index: number,
	entry: PenEntry,
	choose: (number) -> ()
): Card
	local trove = Trove.new()
	local card: Frame = trove:Add(Layers.frame(`Beast{index}`, nil))
	card.LayoutOrder = index
	local slot = ItemSlot.new(card, {
		icon = BEAST_ICON,
		rarity = BeastRegistry.get(entry.species).rarity,
		tag = PanelWindow.tagOf(entry),
		onActivated = function()
			choose(index)
		end,
	})
	Layers.own(trove, slot)
	slot.instance.Name = `Slot{index}`
	slot.instance.AnchorPoint = Vector2.new(0.5, 0)
	slot.instance.Position = UDim2.fromScale(0.5, 0)
	-- Two lines for the name: that of a mutation does not fit in one.
	local name = Label.new(card, { text = PanelWindow.nameOf(entry), size = "small" })
	Layers.own(trove, name)
	name.instance.Position = UDim2.new(0, 0, 1, -3 * SMALL)
	name.instance.Size = UDim2.new(1, 0, 0, 2 * SMALL)
	local rate = Label.new(card, { text = PanelWindow.rateOf(entry), size = "small" })
	Layers.own(trove, rate)
	rate.instance.Position = UDim2.new(0, 0, 1, -SMALL)
	card.Parent = grid
	return { entry = entry, slot = slot, trove = trove }
end

-- Marks the chosen card and shows its sale, pulsing while the sale waits for its confirmation.
local function showChoice(view: View)
	local choice = view.chosen
	for index, card in view.cards do
		card.slot.setSelected(choice ~= nil and choice.index == index)
	end
	local confirming = choice ~= nil and choice.confirmUntil ~= nil
	if confirming and view.stopPulse == nil then
		view.stopPulse = Motion.pulse(view.column.sellScale)
	elseif not confirming and view.stopPulse then
		local stop = view.stopPulse
		view.stopPulse = nil
		stop()
	end
	view.column.show(if choice then choice.entry else nil, confirming)
end

-- Brings the grid in line with the pen, place by place: a card whose place now holds another
-- kind of beast, or none, goes and a new one is built there; the others stay where they are. A
-- choice whose beast left its place is dropped.
local function refresh(view: View)
	local pen = view.economy.pen()
	local cards = view.cards
	for index = 1, math.max(#cards, #pen) do
		local card = cards[index]
		if card and not PanelWindow.same(card.entry, pen[index]) then
			card.trove:Destroy()
			card = nil
		end
		local entry = pen[index]
		if card == nil and entry then
			card = buildCard(view.grid, index, entry, function(chosen: number)
				view.chosen = { index = chosen, entry = view.cards[chosen].entry }
				showChoice(view)
			end)
		end
		cards[index] = card
	end
	local choice = view.chosen
	if choice and not PanelWindow.same(choice.entry, pen[choice.index]) then
		view.chosen = nil
	end
	view.empty.instance.Visible = #pen == 0
	local capacity = view.economy.penCapacity()
	view.column.setCount(`{Format.thousands(#pen)}/{Format.thousands(capacity)}`)
	showChoice(view)
end

-- The first press asks for confirmation; a second one before it runs out sells, unless it comes
-- so soon that it is a double tap.
local function pressSell(view: View)
	local choice = view.chosen
	if choice == nil then
		return
	end
	local now = view.clock()
	local answer = PanelWindow.answer(now, choice.confirmUntil)
	if answer == "confirm" then
		view.chosen = nil
		view.economy.sell(choice.index, choice.entry)
	elseif answer == "ask" then
		choice.confirmUntil = now + PANELS.ConfirmSeconds
	end
	showChoice(view)
end

-- Puts the sale back to its first press once the confirmation has run out.
local function expire(view: View)
	local choice = view.chosen
	if choice and choice.confirmUntil and view.clock() >= choice.confirmUntil then
		choice.confirmUntil = nil
		showChoice(view)
	end
end

-- The grid of the beasts and the message of an empty pen, at the left of `body`.
local function buildGrid(body: Frame, trove: Packages.Trove): (ScrollingFrame, Label.Handle)
	local area = Layers.frame("BeastsArea", body)
	area.Position = UDim2.fromOffset(PANELS.Padding, PANELS.Padding)
	area.Size = UDim2.new(1, -(PANELS.Detail + 3 * PANELS.Padding), 1, -2 * PANELS.Padding)
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(PANELS.Card.X, PANELS.Card.Y)
	layout.CellPadding = UDim2.fromOffset(PANELS.Gap, PANELS.Gap)
	local grid = PanelWindow.scroller(area, "Beasts", layout)
	local empty = Label.new(area, { text = EMPTY_TEXT, size = "body" })
	Layers.own(trove, empty)
	empty.instance.AnchorPoint = Vector2.new(0.5, 0.5)
	empty.instance.Position = UDim2.fromScale(0.5, 0.5)
	return grid, empty
end

-- Keeps `view` in step with the pen and the frames of `ctx`, and lets go of it with `trove`.
local function follow(view: View, ctx: ClientContext, trove: Packages.Trove)
	trove:Add(function()
		local stop = view.stopPulse
		if stop then
			stop()
		end
		for _, card in view.cards do
			card.trove:Destroy()
		end
	end)
	local frame = ctx.deps.frame
	if frame then
		trove:Connect(frame, function()
			expire(view)
		end)
	end
	trove:Connect(view.economy.PenChanged, function()
		refresh(view)
	end)
end

-- Builds the screen under `parent`, the root of the panel layer, and returns its handle.
function PenPanel.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local windowProps: PanelWindow.Props =
		{ title = TITLE, header = "green", icon = BEAST_ICON, panel = "Pen" }
	local window = PanelWindow.new(root, ctx, windowProps, trove)
	local grid, empty = buildGrid(window.body, trove)
	-- The sale button exists before the view that answers it; it calls through this.
	local onSell: () -> () = function() end
	local column = PenColumn.new(window.body, trove, function()
		onSell()
	end)
	local view: View = {
		economy = ctx.EconomyControls,
		clock = ctx.deps.clock or os.clock,
		grid = grid,
		empty = empty,
		column = column,
		cards = {},
		chosen = nil,
		stopPulse = nil,
	}
	onSell = function()
		pressSell(view)
	end
	follow(view, ctx, trove)
	refresh(view)
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return PenPanel
