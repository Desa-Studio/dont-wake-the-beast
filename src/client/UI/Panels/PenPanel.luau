--!strict
-- PenPanel: the panel of the player's pen: a grid of its beasts (PenCards) and a column with the count
-- and the sale of the chosen one (PenColumn). A sale asks for a second press within ConfirmSeconds,
-- while the button turns red and pulses, and then waits for the server: a refusal leaves the beast
-- chosen, to try again. An empty pen sends the player out to catch, after the arrow of TutorialView.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local PanelStates = require(script.Parent.PanelStates)
local PanelWindow = require(script.Parent.PanelWindow)
local PenCards = require(script.Parent.PenCards)
local PenColumn = require(script.Parent.PenColumn)

type ClientContext = ClientContext.ClientContext
type PenEntry = Economy.PenEntry

local NAME = "PenPanel"
local PANEL: ClientContext.PanelName = "Pen"
local BEAST_ICON = "Paw"
local TEXTS = Copy.Panels.Pen
local PANELS = Theme.Panels

-- Seconds the pen may come after the answer of a sale: without it by then, there was no sale.
local PEN_SECONDS = 1

-- The beast the player chose, at its place in the pen, until when a press confirms its sale, whether it
-- is sold and waits for the server, and until when the pen may come once the request waits no more.
type Choice = {
	index: number,
	entry: PenEntry,
	confirmUntil: number?,
	isSold: boolean,
	penUntil: number?,
}

-- What the panel shows and what it remembers between events. `lockedTo` is the level of the Pen upgrade
-- that opens the places at the end of the grid, in `locked`.
type View = {
	ctx: ClientContext,
	clock: () -> number,
	setLoaded: (isLoaded: boolean) -> (),
	grid: ScrollingFrame,
	empty: Frame,
	column: PenColumn.Column,
	cards: { PenCards.Card },
	locked: Packages.Trove,
	lockedTo: number?,
	chosen: Choice?,
	pulse: Pulse.Holder,
}

local PenPanel = {}

-- How the button of the sale is for `choice`.
local function saleOf(choice: Choice): PanelWindow.SaleState
	if choice.isSold then
		return "waiting"
	end
	return if choice.confirmUntil then "confirm" else "ready"
end

-- Marks the chosen card and shows its sale, pulsing while the sale waits for its confirmation.
local function showChoice(view: View)
	local choice = view.chosen
	for index, card in view.cards do
		card.slot.setSelected(choice ~= nil and choice.index == index)
	end
	local isConfirming = choice ~= nil and saleOf(choice) == "confirm"
	Pulse.toggle(view.pulse, view.column.sellScale, isConfirming)
	if choice then
		view.column.show(choice.entry, saleOf(choice))
	else
		view.column.clear(#view.cards > 0)
	end
end

-- Shows at the end of the grid the places that the next level of the Pen upgrade opens, if there is
-- one and the levels have come.
local function refreshLocked(view: View)
	local economy = view.ctx.EconomyControls
	local level = economy.upgrades().Pen
	local hasNext = economy.isLoaded("upgrades") and UpgradeRules.price("Pen", level) ~= nil
	local target = if hasNext then level + 1 else nil
	if target == view.lockedTo then
		return
	end
	view.lockedTo = target
	view.locked:Clean()
	if target then
		PenCards.locked(view.grid, target, function()
			view.ctx.PanelControls.open("Upgrades")
		end, view.locked)
	end
end

-- Chooses the beast at `index` of the pen. One sale waits at a time: the player does not leave it for
-- another beast.
local function choose(view: View, index: number)
	local choice = view.chosen
	if choice == nil or not choice.isSold then
		view.chosen = { index = index, entry = view.cards[index].entry, isSold = false }
		showChoice(view)
	end
end

-- Brings the grid in line with the pen: the card of a beast that stays goes with it to its place, one of
-- a beast that left goes, and only a new beast has one built. A choice whose beast left its place is
-- dropped.
local function refresh(view: View)
	local economy = view.ctx.EconomyControls
	local pen, left = economy.pen(), view.cards
	view.setLoaded(economy.isLoaded("pen"))
	local cards: { PenCards.Card } = {}
	for index, entry in pen do
		local card = PanelWindow.takeAlike(left, entry)
			or PenCards.beast(view.grid, entry, function(chosen: number)
				choose(view, chosen)
			end)
		card.place(index)
		cards[index] = card
	end
	for _, card in left do
		card.trove:Destroy()
	end
	view.cards = cards
	local choice = view.chosen
	if choice and not PanelWindow.same(choice.entry, pen[choice.index]) then
		view.chosen = nil
	end
	view.empty.Visible, view.grid.Visible = #pen == 0, #pen > 0
	local capacity = economy.penCapacity()
	view.column.setCount(`{Format.thousands(#pen)}/{Format.thousands(capacity)}`)
	refreshLocked(view)
	showChoice(view)
end

-- The first press asks for confirmation; a second one before it runs out sells, unless it comes
-- so soon that it is a double tap.
local function pressSell(view: View)
	local choice = view.chosen
	if choice == nil or view.ctx.EconomyControls.isWaiting("sell") then
		return
	end
	local now = view.clock()
	local answer = PanelWindow.answer(now, choice.confirmUntil)
	if answer == "confirm" then
		choice.confirmUntil, choice.isSold = nil, true
		view.ctx.EconomyControls.sell(choice.index, choice.entry)
	elseif answer == "ask" then
		choice.confirmUntil = now + PANELS.ConfirmSeconds
	end
	showChoice(view)
end

-- Puts the sale back to its first press.
local function settle(view: View)
	local choice = view.chosen
	if choice then
		choice.confirmUntil, choice.isSold, choice.penUntil = nil, false, nil
		showChoice(view)
	end
end

-- Lets the confirmation of the chosen beast run out, and its sale when the server never answered or the
-- pen stayed as it was.
local function expire(view: View)
	local choice, now = view.chosen, view.clock()
	if choice == nil then
		return
	elseif choice.isSold and not view.ctx.EconomyControls.isWaiting("sell") then
		choice.penUntil = choice.penUntil or now + PEN_SECONDS
	end
	local limit = choice.confirmUntil or choice.penUntil
	if limit and now >= limit then
		settle(view)
	end
end

-- The grid of the beasts and what an empty pen says, at the left of `content`.
local function buildGrid(
	content: Frame,
	onGo: () -> (),
	trove: Packages.Trove
): (ScrollingFrame, Frame)
	local area = Layers.frame("BeastsArea", content)
	area.Position = UDim2.fromOffset(PANELS.Padding, PANELS.Padding)
	area.Size = UDim2.new(1, -(PANELS.Detail + 3 * PANELS.Padding), 1, -2 * PANELS.Padding)
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(PANELS.Card.X, PANELS.Card.Y)
	layout.CellPadding = UDim2.fromOffset(PANELS.Gap, PANELS.Gap)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local grid = PanelWindow.scroller(area, "Beasts", layout)
	local empty = PanelStates.poster(area, {
		name = "EmptyPen",
		icon = BEAST_ICON,
		text = TEXTS.Empty,
		button = { name = "GoButton", text = TEXTS.Go, onActivated = onGo },
	}, trove)
	return grid, empty
end

-- Keeps `view` in step with the pen and the frames of its context, and lets go of it with `trove`.
local function follow(view: View, trove: Packages.Trove)
	local ctx = view.ctx
	local economy = ctx.EconomyControls
	trove:Add(function()
		Pulse.toggle(view.pulse, view.column.sellScale, false)
		for _, card in view.cards do
			card.trove:Destroy()
		end
	end)
	local frame = ctx.deps.frame
	if frame then
		trove:Connect(frame, function()
			debug.profilebegin(NAME)
			expire(view)
			debug.profileend()
		end)
	end
	trove:Connect(economy.PenChanged, function()
		-- The beast that was sold is gone, even if another one like it took its place. The pen may
		-- come before the answer.
		if view.chosen and view.chosen.isSold then
			view.chosen = nil
		end
		refresh(view)
	end)
	trove:Connect(economy.UpgradesChanged, function()
		refreshLocked(view)
	end)
	trove:Connect(economy.Refused, function()
		if view.chosen and view.chosen.isSold and not economy.isWaiting("sell") then
			settle(view)
		end
	end)
	-- A confirmation does not wait behind a closed panel.
	trove:Connect(ctx.PanelControls.Changed, function(current: ClientContext.PanelName?)
		if current ~= PANEL and view.chosen and not view.chosen.isSold then
			settle(view)
		end
	end)
end

-- Builds the screen under `parent`, the root of the panel layer, and returns its handle.
function PenPanel.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local windowProps: PanelWindow.Props =
		{ title = TEXTS.Title, header = "green", icon = BEAST_ICON, panel = PANEL }
	local body = PanelWindow.new(root, ctx, windowProps, trove).body
	local content = Layers.frame("Content", body)
	local grid, empty = buildGrid(content, function()
		ctx.PanelControls.close()
		ctx.TutorialView.leadToBeast()
	end, trove)
	local view: View
	local column = PenColumn.new(content, trove, function()
		pressSell(view)
	end)
	local built: View = {
		ctx = ctx,
		clock = ctx.deps.clock or os.clock,
		setLoaded = PanelStates.waiting(body, content, PANELS.Waiting.Pen, trove),
		grid = grid,
		empty = empty,
		column = column,
		cards = {},
		locked = trove:Extend(),
		lockedTo = nil,
		chosen = nil,
		pulse = {},
	}
	view = built
	follow(view, trove)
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
