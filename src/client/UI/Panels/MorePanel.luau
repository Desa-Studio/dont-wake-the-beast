--!strict
-- MorePanel: the menu, which opens from anywhere what has a stand on the plot (the pen, the upgrades, the
-- rebirth and the biomes), the gifts and the settings, and the shop and the index, whose buttons a phone has
-- only at the plaza and the plots (spec 011, AA): one tile each, with the key of each. It is the way there of the
-- gamepad.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local PanelMarks = require(script.Parent.Parent.Hud.PanelMarks)
local Button = require(script.Parent.Parent.Primitives.Button)
local KeyHint = require(script.Parent.Parent.Primitives.KeyHint)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local PanelWindow = require(script.Parent.PanelWindow)

type PanelName = ClientContext.PanelName

local NAME = "MorePanel"
local PANEL: PanelName = "More"
local PLACE = Theme.More
local TEXTS = Copy.Panels
local NAMES = Copy.Hud.Panels

-- One tile, left to right and down, in the order of their keys: the panel it opens, its label, its icon and its theme.
type Tile = { read panel: PanelName, read text: string, read icon: string, read theme: string }

local TILES: { Tile } = {
	{ panel = "Pen", text = NAMES.Pen, icon = "Paw", theme = "blue" },
	{ panel = "Upgrades", text = NAMES.Upgrades, icon = "Upgrades", theme = "green" },
	{ panel = "Rebirth", text = NAMES.Rebirth, icon = "Rebirth", theme = "orange" },
	{ panel = "Biomes", text = TEXTS.Biomes, icon = "Meadow", theme = "yellow" },
	{ panel = "Shop", text = NAMES.Shop, icon = "Shop", theme = "robux" },
	{ panel = "Index", text = TEXTS.Index, icon = "Index", theme = "blue" },
	{ panel = "Codes", text = Copy.Rewards.Title, icon = "Gift", theme = "red" },
	{ panel = "Settings", text = TEXTS.Settings, icon = "Settings", theme = "purple" },
}
table.freeze(TILES)

local MorePanel = {}

-- The name of the button that opens `panel`: OpenShop is the one of Hud/PanelButtons.
local function nameOf(panel: PanelName): string
	return if panel == "Shop" then "ShopTile" else `Open{panel}`
end

-- Where the tiles go, over the glass of `body`.
local function buildGrid(body: Frame): Frame
	local grid = Layers.frame("Grid", PanelWindow.glass(body))
	grid.ZIndex = Layers.Z.Text
	local layout = Instance.new("UIGridLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.FillDirectionMaxCells = PLACE.Columns
	layout.CellSize = UDim2.fromOffset(PLACE.Tile.Size.X, PLACE.Tile.Size.Y)
	layout.CellPadding = UDim2.fromOffset(PLACE.Gap, PLACE.Gap)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	return grid
end

-- Builds the screen under `parent`, the root of the panel layer, and returns its handle.
function MorePanel.build(
	parent: Instance,
	ctx: ClientContext.ClientContext
): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local window = PanelWindow.new(root, ctx, {
		title = TEXTS.More,
		header = "blue",
		icon = "More",
		panel = PANEL,
		size = PLACE.Window,
	}, trove)
	local grid = buildGrid(window.body)
	for index, tile in TILES do
		local button = Button.new(grid, {
			text = tile.text,
			theme = tile.theme,
			style = "Stud",
			icon = tile.icon,
			onActivated = function()
				ctx.PanelControls.open(tile.panel)
			end,
		})
		Layers.own(trove, button)
		button.setTile(true, PLACE.Tile)
		button.instance.Name = nameOf(tile.panel)
		button.instance.LayoutOrder = index
		PanelMarks.attach(button.instance, { tile.panel }, trove)
		Layers.own(trove, KeyHint.new(button.instance, ctx, tile.panel))
	end
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return MorePanel
