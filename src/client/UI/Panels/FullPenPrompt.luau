--!strict
-- FullPenPrompt: the choice of what to sell when a beast arrives at a full pen: the beast that
-- arrives first, tagged New, then the beasts of the pen, each with what selling it pays. It opens
-- while the beast waits (PanelControls) and choosing one asks the server to make room.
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
local Theme = require(script.Parent.Parent.Theme)
local PanelWindow = require(script.Parent.PanelWindow)

type ClientContext = ClientContext.ClientContext
type PenEntry = Economy.PenEntry

local NAME = "FullPenPrompt"
local TITLE = "Your pen is full!"
local MESSAGE = "Sell one to make room. The new beast can go too."
local NEW_TAG = "New"
local BEAST_ICON = "Paw"
local COLORS = Theme.Colors
local SIZES = Theme.Sizes
local PANELS = Theme.Panels
local CHOICE = PANELS.Choice
local BODY_HEIGHT = SIZES.Text.body.Height

local FullPenPrompt = {}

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
	trove: Packages.Trove,
	onSell: () -> ()
)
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
	local sell = Button.new(row, {
		text = PanelWindow.sellText(entry),
		theme = "cash",
		style = "Glossy",
		onActivated = onSell,
	})
	Layers.own(trove, sell)
	sell.instance.Name = "SellButton"
	sell.instance.AnchorPoint = Vector2.new(1, 0.5)
	sell.instance.Position = UDim2.new(1, -PANELS.Gap, 0.5, 0)
	sell.instance.Size = UDim2.fromOffset(CHOICE.Button.X, CHOICE.Button.Y)
	row.Parent = list
end

-- A key that changes when the beasts to choose from do.
local function keyOf(arriving: PenEntry?, pen: { PenEntry }): string
	local parts = {}
	for _, entry in pen do
		table.insert(parts, `{entry.species}:{entry.mutation or ""}`)
	end
	local first = if arriving then `{arriving.species}:{arriving.mutation or ""}` else "none"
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
		{ title = TITLE, header = "gold", icon = BEAST_ICON, panel = "FullPen" }
	local window = PanelWindow.new(root, ctx, windowProps, trove)
	local list = buildBody(window.body, trove)
	local economy = ctx.EconomyControls
	local choices: Packages.Trove = trove:Extend()
	local shownKey: string? = nil
	local function refresh()
		local arriving, pen = economy.fullPen(), economy.pen()
		local key = keyOf(arriving, pen)
		if key == shownKey then
			return
		end
		shownKey = key
		choices:Clean()
		if arriving == nil then
			return
		end
		buildChoice(list, 0, arriving, choices, function()
			economy.resolveFullPen(0, arriving)
		end)
		for index, entry in pen do
			buildChoice(list, index, entry, choices, function()
				economy.resolveFullPen(index, entry)
			end)
		end
	end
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
