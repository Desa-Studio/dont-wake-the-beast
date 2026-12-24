--!strict
-- CollectionTabs: the tabs of the collection panel, as many as Config has biomes and one more: a row,
-- a column on a phone or, when a column has no room for all, two columns of icons over the name of the
-- one that shows. A biome whose icon nobody drew shows its name, or its first letter.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Assets = require(script.Parent.Parent.Assets)
local Button = require(script.Parent.Parent.Primitives.Button)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local ThemeCollection = require(script.Parent.Parent.ThemeCollection)
local CollectionOffers = require(script.Parent.CollectionOffers)
local PanelWindow = require(script.Parent.PanelWindow)

local TABS = CollectionOffers.tabs
local SIZES = Theme.Collection
local SHOWN, OTHER, WAITING = "yellow", "blue", "cash"

type Layout = ThemeCollection.Layout

export type Handle = {
	-- Marks `tab` as the one that shows, and those of `waiting`, which have something to collect.
	read select: (tab: string, waiting: { [string]: boolean }) -> (),
	read place: (layout: Layout) -> (),
}

-- One tab: its button and the outline that marks it.
type Tab = { name: string, hasIcon: boolean, button: Button.Handle, ring: UIStroke }

local CollectionTabs = {}

-- The layout of a phone, or of a bigger screen, for as many tabs as there are.
function CollectionTabs.layoutFor(compact: boolean): Layout
	if not compact then
		return SIZES.Wide
	end
	return if #TABS > SIZES.ColumnTabs then SIZES.Dense else SIZES.Compact
end

local function buildTab(
	content: Frame,
	name: string,
	order: number,
	onTab: (tab: string) -> (),
	trove: Packages.Trove
): Tab
	local hasIcon = Assets.Icons[name] ~= nil
	local button = Button.new(content, {
		text = name,
		theme = OTHER,
		style = "Stud",
		icon = if hasIcon then name else nil,
		onActivated = function()
			onTab(name)
		end,
	})
	Layers.own(trove, button)
	button.instance.Name = `{name}Tab`
	button.instance.LayoutOrder = order
	local body = assert(button.instance:FindFirstChild("Body"), "expected the body of a button")
	local ring = Layers.line(body, 0, Theme.Colors.White, 0)
	ring.Thickness = Theme.Sizes.Slot.Stroke
	ring.Enabled = false
	return { name = name, hasIcon = hasIcon, button = button, ring = ring }
end

-- The plate that names the tab that shows, where the tabs have no labels.
local function buildPlate(content: Frame, trove: Packages.Trove): (Frame, Label.Handle)
	local plate = Layers.frame("TabName", content)
	plate.AnchorPoint = Vector2.new(0, 1)
	plate.Position = UDim2.fromScale(0, 1)
	PanelWindow.dress(plate)
	local label = Label.new(plate, { text = "", size = "body" })
	Layers.own(trove, label)
	label.instance.AnchorPoint = Vector2.new(0.5, 0.5)
	label.instance.Position = UDim2.fromScale(0.5, 0.5)
	label.instance.Size = UDim2.new(1, -Theme.Panels.Gap, 0, Theme.Sizes.Text.body.Height)
	label.instance.ZIndex = Layers.Z.Text
	return plate, label
end

-- Puts `tab`, the one at `index`, where `layout` says.
local function placeTab(tab: Tab, index: number, layout: Layout)
	local shape, gap = layout.Tab, layout.TabGap
	local columns, width = layout.Columns or #TABS, shape.Size.X
	if layout.Columns == nil then
		width = math.min(width, (layout.Width - (#TABS - 1) * gap) / #TABS)
	end
	local size = Vector2.new(width, shape.Size.Y)
	local step = Vector2.new((index - 1) % columns, (index - 1) // columns)
		* (size + Vector2.one * gap)
	local isNamed = shape.Text > 0
	if tab.hasIcon then
		tab.button.setText(if isNamed then tab.name else "")
	else
		tab.button.setText(if isNamed then tab.name else string.sub(tab.name, 1, 1))
	end
	tab.button.setTile(true, {
		Size = size,
		Icon = shape.Icon,
		Center = shape.Center,
		Text = if tab.hasIcon then shape.Text else size.Y - SIZES.TabRoom,
		Padding = shape.Padding,
	})
	tab.button.instance.Position = UDim2.fromOffset(step.X, step.Y)
end

-- Builds the tabs in `content`, owned by `trove`. `onTab` is told of each press.
function CollectionTabs.new(
	content: Frame,
	onTab: (tab: string) -> (),
	trove: Packages.Trove
): Handle
	local tabs: { Tab } = {}
	for order, name in TABS do
		table.insert(tabs, buildTab(content, name, order, onTab, trove))
	end
	local plate, label = buildPlate(content, trove)
	return table.freeze({
		select = function(name: string, waiting: { [string]: boolean })
			label.setText(name)
			for _, tab in tabs do
				local other = if waiting[tab.name] then WAITING else OTHER
				tab.button.setTheme(if tab.name == name then SHOWN else other)
				tab.ring.Enabled = tab.name == name
			end
		end,
		place = function(layout: Layout)
			for index, tab in tabs do
				placeTab(tab, index, layout)
			end
			local columns = layout.Columns or 1
			local width = columns * layout.Tab.Size.X + (columns - 1) * layout.TabGap
			plate.Visible = layout.Plate ~= nil
			plate.Size = UDim2.fromOffset(width, layout.Plate or 0)
		end,
	})
end

return CollectionTabs
