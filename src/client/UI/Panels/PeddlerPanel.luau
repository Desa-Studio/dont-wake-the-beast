--!strict
-- PeddlerPanel: the window of the night peddler (spec 009, K): what is on each of his shelves in this visit, a card
-- each, and in the header how long he stays. It is opened by his circle (Controllers/PeddlerView): it has no button
-- and no key of its own.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Config = require(ReplicatedStorage.Shared.Config.Peddler)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Peddler = require(ReplicatedStorage.Shared.Types.Peddler)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Toast = require(script.Parent.Parent.Primitives.Toast)
local Window = require(script.Parent.Parent.Primitives.Window)
local Refusal = require(script.Parent.Parent.Refusal)
local Theme = require(script.Parent.Parent.Theme)
local ThemePeddler = require(script.Parent.Parent.ThemePeddler)
local ThemeWindows = require(script.Parent.Parent.ThemeWindows)
local PanelCards = require(script.Parent.PanelCards)
local PanelMoves = require(script.Parent.PanelMoves)
local PanelWindow = require(script.Parent.PanelWindow)
local PeddlerCard = require(script.Parent.PeddlerCard)

type ClientContext = ClientContext.ClientContext

local NAME = "PeddlerPanel"
local PANEL: ClientContext.PanelName = "Peddler"
local TIME = ThemePeddler.Time

local PeddlerPanel = {}

-- The time he stays, on a pill in the header of `window`.
local function buildTime(window: Window.Handle, trove: Packages.Trove): Label.Handle
	local header =
		assert(window.closeButton.instance.Parent, "PeddlerPanel: the window has no header")
	local pill = PanelCards.pill(header, "Time")
	pill.AnchorPoint = Vector2.new(1, 0.5)
	pill.Position = UDim2.new(1, -TIME.Right, 0.5, 0)
	pill.Size = UDim2.fromOffset(TIME.Size.X, TIME.Size.Y)
	local label = Label.new(pill, { text = "", size = "body" })
	Layers.own(trove, label)
	label.instance.AnchorPoint = Vector2.new(0, 0.5)
	label.instance.Position = UDim2.new(0, 4, 0.5, 0)
	label.instance.Size = UDim2.new(1, -8, 0, Theme.Sizes.Text.body.Height)
	return label
end

-- The row of his cards inside `body`: they are always as many as his shelves, so it is no wider than they are and it
-- goes in the middle. It scrolls where they do not fit.
local function buildShelf(body: Instance): ScrollingFrame
	local shelf = PanelCards.shelf(body, "Cards")
	local count, look = #Config.Shelves, ThemeWindows.Shelf
	local width = count * ThemeWindows.Beast.Width + (count - 1) * look.Gap + 2 * look.Inset
	shelf.AnchorPoint = Vector2.new(0.5, 0)
	shelf.Position = UDim2.fromScale(0.5, 0)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(width, math.huge)
	limit.Parent = shelf
	return shelf
end

-- Names what `stock` holds, but for whether it is sold: a card is made once for it.
local function nameOf(stock: Peddler.StockView): string
	local names = { tostring(stock.visit) }
	for _, offer in stock.offers do
		table.insert(names, `{offer.goods}{offer.species}{offer.price}`)
	end
	return table.concat(names, ":")
end

-- Writes `cards` for what `stock` holds and what the player has.
local function write(cards: { PeddlerCard.Handle }, stock: Peddler.StockView, ctx: ClientContext)
	local economy = ctx.EconomyControls
	local hasRoom = #economy.pen() < economy.penCapacity()
	for index, card in cards do
		card.update(stock.offers[index], {
			coins = economy.coins(),
			hasRoom = hasRoom,
			isWaiting = ctx.PeddlerControls.isWaiting(index),
		})
	end
end

-- The function that has in `shelf` the cards of what he sells now: new ones for another visit, and the ones there
-- are brought up to date otherwise. `cards` holds them.
local function keeper(
	shelf: ScrollingFrame,
	ctx: ClientContext,
	cards: { PeddlerCard.Handle },
	trove: Packages.Trove
): () -> ()
	local controls = ctx.PeddlerControls
	-- The offers the cards were made for, but for whether they are sold.
	local made = ""
	local function clear()
		for _, card in cards do
			card.destroy()
		end
		table.clear(cards)
	end
	trove:Add(clear)
	local function build(stock: Peddler.StockView)
		clear()
		for index, offer in stock.offers do
			cards[index] = PeddlerCard.new(shelf, {
				shelf = index,
				offer = offer,
				beastView = ctx.BeastView,
				clock = ctx.deps.clock or os.clock,
				onBuy = function()
					controls.buy(index)
				end,
			})
		end
	end
	return function()
		local stock = controls.stock()
		if stock == nil then
			return
		end
		local wanted = nameOf(stock)
		if wanted ~= made then
			made = wanted
			build(stock)
		end
		write(cards, stock, ctx)
	end
end

-- Has `cards` celebrate what was bought, and shake with the words of what was refused.
local function followPurchases(
	ctx: ClientContext,
	cards: { PeddlerCard.Handle },
	trove: Packages.Trove
)
	local controls = ctx.PeddlerControls
	local asked: { [number]: boolean } = {}
	trove:Connect(controls.Changed, function()
		for index in cards do
			asked[index] = asked[index] or controls.isWaiting(index)
		end
	end)
	trove:Connect(controls.Bought, function(shelf: number)
		asked[shelf] = nil
		local card = cards[shelf]
		if card then
			card.celebrate()
		end
	end)
	trove:Connect(controls.Refused, function(code: string)
		for index, card in cards do
			if asked[index] and not controls.isWaiting(index) then
				asked[index] = nil
				card.shake()
			end
		end
		Toast.show(Refusal.text("Peddler", code), "bad")
	end)
end

-- Builds the screen under `parent`, the root of the panel layer, and returns its handle.
function PeddlerPanel.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local windowProps: PanelWindow.Props = {
		title = Copy.Peddler.Name,
		header = "purple",
		icon = "Sleep",
		panel = PANEL,
		taken = TIME.Right + TIME.Size.X + TIME.Gap,
	}
	local window = PanelWindow.new(root, ctx, windowProps, trove)
	local time = buildTime(window, trove)
	local shelf = buildShelf(window.body)
	local cards: { PeddlerCard.Handle } = {}
	local refresh = keeper(shelf, ctx, cards, trove)
	-- Before the cards come in, which they do as the window opens.
	trove:Connect(ctx.PeddlerControls.Changed, refresh)
	trove:Connect(ctx.EconomyControls.CoinsChanged, refresh)
	trove:Connect(ctx.EconomyControls.PenChanged, refresh)
	refresh()
	PanelMoves.enterShelf(shelf, ctx, PANEL, trove)
	followPurchases(ctx, cards, trove)
	local frame = ctx.deps.frame
	if frame then
		trove:Connect(frame, function(seconds: number)
			if ctx.PanelControls.current() ~= PANEL then
				return
			end
			debug.profilebegin(NAME)
			local left = Format.clock(ctx.PeddlerControls.toClose())
			time.setText(string.format(Copy.Peddler.Leaves, left))
			for _, card in cards do
				card.sway(seconds)
			end
			debug.profileend()
		end)
	end
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return PeddlerPanel
