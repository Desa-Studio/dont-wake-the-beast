--!strict
-- FullPenPrompt: the choice of what to sell when a beast arrives at a full pen: the beast that
-- arrives first, tagged New, then the beasts of the pen, each with what selling it pays. It opens
-- while the beast waits (PanelControls) and choosing one asks the server to make room. As in the
-- pen, a sale needs a second press within ConfirmSeconds: a slip here would sell a Legendary. One
-- the server refuses leaves the prompt open, to try again.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Button = require(script.Parent.Parent.Primitives.Button)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Tag = require(script.Parent.Parent.Primitives.Tag)
local Theme = require(script.Parent.Parent.Theme)
local PanelWindow = require(script.Parent.PanelWindow)

type ClientContext = ClientContext.ClientContext
type PenEntry = Economy.PenEntry

local NAME = "FullPenPrompt"
local PANEL: ClientContext.PanelName = "FullPen"
local BEAST_ICON = "Paw"
local TEXTS = Copy.Panels.FullPen
local COLORS = Theme.Colors
local SIZES = Theme.Sizes
local PANELS = Theme.Panels
local CHOICE = PANELS.Choice
local BODY, SMALL = SIZES.Text.body.Height, SIZES.Text.small.Height

-- A beast to choose, at its place in the pen, its row and the button that sells it.
type Offer = {
	entry: PenEntry,
	index: number,
	row: Frame,
	button: Button.Handle,
	trove: Packages.Trove,
}

-- The beasts to choose from, in `list`, by their place in the pen (0 the one that arrives), the one that
-- waits for its second press with until when it counts, and the last one that was sold.
type Sales = {
	ctx: ClientContext,
	clock: () -> number,
	list: ScrollingFrame,
	offers: { [number]: Offer },
	asked: { index: number, limit: number }?,
	sold: number?,
}

local FullPenPrompt = {}

-- Writes each button as its sale is: while one waits for the server the others wait too, because any
-- sale moves the places of the pen.
local function show(sales: Sales)
	local isWaiting = sales.ctx.EconomyControls.isWaiting("resolve")
	local asked = sales.asked
	for index, offer in sales.offers do
		local state: PanelWindow.SaleState = "ready"
		if isWaiting then
			state = if sales.sold == index then "waiting" else "off"
		elseif asked and asked.index == index then
			state = "confirm"
		end
		PanelWindow.showSale(offer.button, offer.entry, state)
	end
end

-- Puts the sale that waits for its second press back to the first.
local function forget(sales: Sales)
	if sales.asked then
		sales.asked = nil
		show(sales)
	end
end

-- A press on the button of the beast at `index`: the first one asks for another, and the second one in
-- time sells, unless it comes so soon that it is a double tap.
local function press(sales: Sales, index: number)
	local economy = sales.ctx.EconomyControls
	if economy.isWaiting("resolve") then
		return
	end
	local asked, now = sales.asked, sales.clock()
	local answer =
		PanelWindow.answer(now, if asked and asked.index == index then asked.limit else nil)
	if answer == "confirm" then
		sales.asked, sales.sold = nil, index
		economy.resolveFullPen(index, sales.offers[index].entry)
	elseif answer == "ask" then
		sales.asked = { index = index, limit = now + PANELS.ConfirmSeconds }
	end
	show(sales)
end

-- Forgets the sale that waits once its time to confirm has run out or the prompt closes, and follows
-- the one the server has to answer.
local function follow(sales: Sales, trove: Packages.Trove)
	local ctx = sales.ctx
	local frame = ctx.deps.frame
	if frame then
		trove:Connect(frame, function()
			debug.profilebegin(NAME)
			if sales.asked and sales.clock() >= sales.asked.limit then
				forget(sales)
			end
			debug.profileend()
		end)
	end
	trove:Connect(ctx.PanelControls.Changed, function(current: ClientContext.PanelName?)
		if current ~= PANEL then
			forget(sales)
		end
	end)
	trove:Connect(ctx.EconomyControls.WaitingChanged, function()
		show(sales)
	end)
end

-- The button at the right of `row`, owned by `trove`, that calls `onPress`.
local function buildSale(row: Frame, onPress: () -> (), trove: Packages.Trove): Button.Handle
	local sell =
		Button.new(row, { text = "", theme = "cash", style = "Glossy", onActivated = onPress })
	Layers.own(trove, sell)
	sell.instance.Name = "SellButton"
	sell.instance.AnchorPoint = Vector2.new(1, 0.5)
	sell.instance.Position = UDim2.new(1, -PANELS.Gap, 0.5, 0)
	sell.instance.Size = UDim2.fromOffset(CHOICE.Button.X, CHOICE.Button.Y)
	return sell
end

-- The green tag that marks the beast that arrives, `left` px from the edge of `row`.
local function buildTag(row: Frame, trove: Packages.Trove, left: number, top: number)
	local tag = Layers.frame("NewTag", row)
	tag.Position = UDim2.fromOffset(left, top)
	tag.Size = UDim2.fromOffset(CHOICE.Tag, SMALL)
	tag.BackgroundTransparency = 0
	Layers.corner(tag, SIZES.Window.Corner)
	Layers.stroke(tag, COLORS.StrokeDark, SIZES.Outline)
	Layers.paint(tag, COLORS.Toasts.good)
	local text = Label.new(tag, { text = TEXTS.New, size = "small" })
	Layers.own(trove, text)
	text.instance.AnchorPoint = Vector2.new(0, 0.5)
	text.instance.Position = UDim2.fromScale(0, 0.5)
end

-- The icon of `entry` at the left of `row`, with the stickers of its size and of its mutation; returns
-- its side.
local function buildIcon(row: Frame, entry: PenEntry, trove: Packages.Trove): number
	local side = CHOICE.Height - 2 * PANELS.Gap
	local icon = Icon.new(row, { name = BEAST_ICON, size = side })
	Layers.own(trove, icon)
	icon.instance.AnchorPoint = Vector2.new(0, 0.5)
	icon.instance.Position = UDim2.new(0, PANELS.Gap, 0.5, 0)
	icon.instance.Rotation = SIZES.WindowIcon.Tilt
	PanelWindow.markMutation(icon.instance, entry, CHOICE.Gem, trove)
	local size = PanelWindow.tagOf(entry)
	if size then
		-- Over the foot of the icon: beside it, it would take the room of the name.
		local tag = Tag.new(row, size)
		Layers.own(trove, tag)
		tag.instance.AnchorPoint = Vector2.new(0.5, 1)
		tag.instance.Position = UDim2.new(0, PANELS.Gap + side / 2, 1, -SIZES.Tag.Stroke)
	end
	return side
end

-- The name of `entry` in `row`, and under it what it makes, after the New tag of the one that arrives.
local function buildWords(
	row: Frame,
	entry: PenEntry,
	place: { read left: number, read isNew: boolean },
	trove: Packages.Trove
)
	local left, top = place.left, (CHOICE.Height - BODY - SMALL) / 2
	local width = CHOICE.Button.X + 2 * PANELS.Gap
	local name = Label.new(row, { text = PanelWindow.nameOf(entry), size = "body", align = "left" })
	Layers.own(trove, name)
	name.instance.Position = UDim2.fromOffset(left, top)
	name.instance.Size = UDim2.new(1, -(left + width), 0, BODY)
	if place.isNew then
		buildTag(row, trove, left, top + BODY)
		left += CHOICE.Tag + PANELS.Gap
	end
	local rate =
		Label.new(row, { text = PanelWindow.rateOf(entry), size = "small", align = "left" })
	Layers.own(trove, rate)
	rate.instance.Position = UDim2.fromOffset(left, top + BODY)
	rate.instance.Size = UDim2.new(1, -(left + width), 0, SMALL)
end

-- The row of `entry` in `list`, with a tag for the one that arrives.
local function buildChoice(
	list: Instance,
	entry: PenEntry,
	isNew: boolean,
	trove: Packages.Trove
): Frame
	local row: Frame = trove:Add(Layers.frame("Choice", nil))
	row.Size = UDim2.new(1, 0, 0, CHOICE.Height)
	row.BackgroundTransparency = SIZES.Slot.Fade
	row.BackgroundColor3 = COLORS.Slot
	Layers.corner(row, SIZES.Window.Corner)
	Layers.stroke(row, COLORS.SlotStroke, SIZES.Outline)
	Layers.fill(row, Theme.Rarities[BeastRegistry.get(entry.species).rarity].Face).Transparency =
		NumberSequence.new(0.6, 1)
	local icon = buildIcon(row, entry, trove)
	local left = 2 * PANELS.Gap + icon
	buildWords(row, entry, { left = left, isNew = isNew }, trove)
	row.Parent = list
	return row
end

-- Puts `offer` at `index` of the list.
local function place(offer: Offer, index: number)
	offer.index = index
	offer.row.Name, offer.row.LayoutOrder = `Choice{index}`, index
end

-- A new offer of `entry` for `index`, 0 for the one that arrives.
local function buildOffer(sales: Sales, index: number, entry: PenEntry): Offer
	local trove = Trove.new()
	local row = buildChoice(sales.list, entry, index == 0, trove)
	local offer: Offer
	local button = buildSale(row, function()
		press(sales, offer.index)
	end, trove)
	offer = { entry = entry, index = index, row = row, button = button, trove = trove }
	place(offer, index)
	return offer
end

-- Offers `arriving` and the beasts of `pen`, or nothing when none arrives: the row of a beast that stays
-- goes with it to its place, and only a new beast has one built.
local function offerAll(sales: Sales, arriving: PenEntry?, pen: { PenEntry })
	local new, left = sales.offers[0], {}
	for index = 1, #sales.offers do
		table.insert(left, sales.offers[index])
	end
	local offers: { [number]: Offer } = {}
	if arriving then
		if new and PanelWindow.same(new.entry, arriving) then
			offers[0], new = new, nil
		else
			offers[0] = buildOffer(sales, 0, arriving)
		end
		for index, entry in pen do
			local offer = PanelWindow.takeAlike(left, entry) or buildOffer(sales, index, entry)
			place(offer, index)
			offers[index] = offer
		end
	end
	if new then
		new.trove:Destroy()
	end
	for _, offer in left do
		offer.trove:Destroy()
	end
	sales.offers = offers
end

-- What tells `entry` from a beast of another kind, in the key below.
local function kindOf(entry: PenEntry): string
	return `{entry.species}:{entry.mutation or ""}:{entry.size or ""}`
end

-- A key that changes when the beasts to choose from do.
local function keyOf(arriving: PenEntry?, pen: { PenEntry }): string
	local parts = {}
	for _, entry in pen do
		table.insert(parts, kindOf(entry))
	end
	local first = if arriving then kindOf(arriving) else "none"
	return `{first}|{table.concat(parts, ",")}`
end

-- The message over the list, and the list of the beasts to choose from, in `body`.
local function buildBody(body: Frame, trove: Packages.Trove): ScrollingFrame
	local message = Label.new(body, { text = TEXTS.Message, size = "body" })
	Layers.own(trove, message)
	message.instance.Position = UDim2.fromOffset(0, PANELS.Padding)
	local area = Layers.frame("ChoicesArea", body)
	local top = 2 * PANELS.Padding + BODY
	area.Position = UDim2.fromOffset(PANELS.Padding, top)
	area.Size = UDim2.new(1, -2 * PANELS.Padding, 1, -(top + PANELS.Padding))
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, PANELS.Gap)
	return PanelWindow.scroller(area, "Choices", layout)
end

-- Builds the screen under `parent`, the root of the panel layer, and returns its handle.
function FullPenPrompt.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local windowProps: PanelWindow.Props =
		{ title = TEXTS.Title, header = "gold", icon = BEAST_ICON, panel = PANEL }
	local window = PanelWindow.new(root, ctx, windowProps, trove)
	local list = buildBody(window.body, trove)
	local economy = ctx.EconomyControls
	local shownKey: string? = nil
	local sales: Sales = { ctx = ctx, clock = ctx.deps.clock or os.clock, list = list, offers = {} }
	trove:Add(function()
		offerAll(sales, nil, {})
	end)
	local function refresh()
		local arriving, pen = economy.fullPen(), economy.pen()
		local key = keyOf(arriving, pen)
		if key == shownKey then
			return
		end
		shownKey = key
		sales.asked, sales.sold = nil, nil
		offerAll(sales, arriving, pen)
		show(sales)
	end
	follow(sales, trove)
	trove:Connect(economy.FullPenChanged, refresh)
	trove:Connect(economy.PenChanged, refresh)
	refresh()
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return FullPenPrompt
