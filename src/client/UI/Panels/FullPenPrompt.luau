--!strict
-- FullPenPrompt: the choice of what to sell when a beast arrives at a full pen: the beast that
-- arrives first, tagged New, then the beasts of the pen, each with what selling it pays. It opens
-- while the beast waits (PanelControls) and choosing one asks the server to make room. As in the
-- pen, a sale needs a second press within ConfirmSeconds: a slip here would sell a Legendary.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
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
local TITLE = "Your pen is full!"
local MESSAGE = "Sell one to make room. The new beast can go too."
local NEW_TAG = "New"
local PANEL: ClientContext.PanelName = "FullPen"
local BEAST_ICON = "Paw"
local COLORS = Theme.Colors
local SIZES = Theme.Sizes
local PANELS = Theme.Panels
local CHOICE = PANELS.Choice
local BODY_HEIGHT = SIZES.Text.body.Height
local SELL_THEME = "cash"
local CONFIRM_THEME = "red"

-- The sale that waits for its second press: the place of its beast, its button with the text it
-- goes back to, and until when the press counts.
type Asked = { index: number, button: Button.Handle, text: string, limit: number }

-- What the rows sell through, and the sale that waits.
type Sales = { ctx: ClientContext, clock: () -> number, asked: Asked? }

local FullPenPrompt = {}

-- Puts the button of the sale that waits back to its first press.
local function forget(sales: Sales)
	local asked = sales.asked
	if asked then
		sales.asked = nil
		asked.button.setText(asked.text)
		asked.button.setTheme(SELL_THEME)
	end
end

-- A press on `button`, which sells `entry`, the beast at `index`: the first one asks for another,
-- and the second one in time sells, unless it comes so soon that it is a double tap.
local function press(sales: Sales, index: number, entry: PenEntry, button: Button.Handle)
	local asked, now = sales.asked, sales.clock()
	local answer =
		PanelWindow.answer(now, if asked and asked.index == index then asked.limit else nil)
	if answer == "ignore" then
		return
	end
	forget(sales)
	if answer == "confirm" then
		sales.ctx.EconomyControls.resolveFullPen(index, entry)
		return
	end
	local text = PanelWindow.sellText(entry)
	local limit = now + PANELS.ConfirmSeconds
	sales.asked = { index = index, button = button, text = text, limit = limit }
	button.setText(`Sure? {text}`)
	button.setTheme(CONFIRM_THEME)
end

-- Forgets the sale that waits once its time to confirm has run out or the prompt closes.
local function expire(sales: Sales, trove: Packages.Trove)
	local frame = sales.ctx.deps.frame
	if frame then
		trove:Connect(frame, function()
			if sales.asked and sales.clock() >= sales.asked.limit then
				forget(sales)
			end
		end)
	end
	trove:Connect(sales.ctx.PanelControls.Changed, function(current: ClientContext.PanelName?)
		if current ~= PANEL then
			forget(sales)
		end
	end)
end

-- The button at the right of `row` that sells `entry`; `onPress` gets the button itself.
local function buildSale(
	row: Frame,
	entry: PenEntry,
	trove: Packages.Trove,
	onPress: (button: Button.Handle) -> ()
)
	local sell: Button.Handle
	sell = Button.new(row, {
		text = PanelWindow.sellText(entry),
		theme = SELL_THEME,
		style = "Glossy",
		onActivated = function()
			onPress(sell)
		end,
	})
	Layers.own(trove, sell)
	sell.instance.Name = "SellButton"
	sell.instance.AnchorPoint = Vector2.new(1, 0.5)
	sell.instance.Position = UDim2.new(1, -PANELS.Gap, 0.5, 0)
	sell.instance.Size = UDim2.fromOffset(CHOICE.Button.X, CHOICE.Button.Y)
end

-- The green tag that marks the beast that arrives.
local function buildTag(row: Frame, trove: Packages.Trove, left: number)
	local tag = Layers.frame("NewTag", row)
	tag.AnchorPoint = Vector2.new(0, 0.5)
	tag.Position = UDim2.new(0, left, 0.5, 0)
	tag.Size = UDim2.fromOffset(CHOICE.Tag, SIZES.Text.small.Height + PANELS.Gap)
	tag.BackgroundTransparency = 0
	Layers.corner(tag, SIZES.Window.Corner)
	Layers.stroke(tag, COLORS.StrokeDark, SIZES.Outline)
	Layers.paint(tag, COLORS.Toasts.good)
	local text = Label.new(tag, { text = NEW_TAG, size = "small" })
	Layers.own(trove, text)
	text.instance.AnchorPoint = Vector2.new(0, 0.5)
	text.instance.Position = UDim2.fromScale(0, 0.5)
end

-- The row of `entry`, the beast at `index` of the pen (0 the one that arrives), in `list`.
local function buildChoice(
	list: Instance,
	index: number,
	entry: PenEntry,
	trove: Packages.Trove
): Frame
	local row: Frame = trove:Add(Layers.frame(`Choice{index}`, nil))
	row.LayoutOrder = index
	row.Size = UDim2.new(1, 0, 0, CHOICE.Height)
	row.BackgroundTransparency = SIZES.Slot.Fade
	row.BackgroundColor3 = COLORS.Slot
	Layers.corner(row, SIZES.Window.Corner)
	Layers.stroke(row, COLORS.SlotStroke, SIZES.Outline)
	Layers.fill(row, Theme.Rarities[BeastRegistry.get(entry.species).rarity].Face).Transparency =
		NumberSequence.new(0.6, 1)
	local iconSize = CHOICE.Height - 2 * PANELS.Gap
	local icon = Icon.new(row, { name = BEAST_ICON, size = iconSize })
	Layers.own(trove, icon)
	icon.instance.AnchorPoint = Vector2.new(0, 0.5)
	icon.instance.Position = UDim2.new(0, PANELS.Gap, 0.5, 0)
	icon.instance.Rotation = SIZES.WindowIcon.Tilt
	local size = PanelWindow.tagOf(entry)
	if size then
		-- Over the foot of the icon: beside it, it would take the room of the name.
		local tag = Tag.new(row, size)
		Layers.own(trove, tag)
		tag.instance.AnchorPoint = Vector2.new(0.5, 1)
		tag.instance.Position = UDim2.new(0, PANELS.Gap + iconSize / 2, 1, -SIZES.Tag.Stroke)
	end
	local left = 2 * PANELS.Gap + iconSize
	if index == 0 then
		buildTag(row, trove, left)
		left += CHOICE.Tag + PANELS.Gap
	end
	local name = Label.new(row, { text = PanelWindow.nameOf(entry), size = "body", align = "left" })
	Layers.own(trove, name)
	name.instance.AnchorPoint = Vector2.new(0, 0.5)
	name.instance.Position = UDim2.new(0, left, 0.5, 0)
	name.instance.Size = UDim2.new(1, -(left + CHOICE.Button.X + 2 * PANELS.Gap), 0, BODY_HEIGHT)
	row.Parent = list
	return row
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
	local message = Label.new(body, { text = MESSAGE, size = "body" })
	Layers.own(trove, message)
	message.instance.Position = UDim2.fromOffset(0, PANELS.Padding)
	local area = Layers.frame("ChoicesArea", body)
	local top = 2 * PANELS.Padding + BODY_HEIGHT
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
		{ title = TITLE, header = "gold", icon = BEAST_ICON, panel = PANEL }
	local window = PanelWindow.new(root, ctx, windowProps, trove)
	local list = buildBody(window.body, trove)
	local economy = ctx.EconomyControls
	local choices: Packages.Trove = trove:Extend()
	local shownKey: string? = nil
	local sales: Sales = { ctx = ctx, clock = ctx.deps.clock or os.clock, asked = nil }
	local function offer(index: number, entry: PenEntry)
		buildSale(buildChoice(list, index, entry, choices), entry, choices, function(button)
			press(sales, index, entry, button)
		end)
	end
	local function refresh()
		local arriving, pen = economy.fullPen(), economy.pen()
		local key = keyOf(arriving, pen)
		if key == shownKey then
			return
		end
		shownKey = key
		sales.asked = nil
		choices:Clean()
		if arriving == nil then
			return
		end
		offer(0, arriving)
		for index, entry in pen do
			offer(index, entry)
		end
	end
	expire(sales, trove)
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
