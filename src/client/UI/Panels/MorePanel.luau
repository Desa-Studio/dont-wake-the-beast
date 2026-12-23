--!strict
-- MorePanel: the menu of the phone, where the panels wait that are not of every trip (decision D103):
-- the biomes, the index and the settings, one tile each. A bigger screen shows their buttons instead.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local HudLayout = require(script.Parent.Parent.Hud.HudLayout)
local PanelMarks = require(script.Parent.Parent.Hud.PanelMarks)
local Button = require(script.Parent.Parent.Primitives.Button)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local PanelWindow = require(script.Parent.PanelWindow)

type PanelName = ClientContext.PanelName

local NAME = "MorePanel"
local PANEL: PanelName = "More"
local PLACE = Theme.More
local TEXTS = Copy.Panels

-- One tile, left to right: the panel it opens, its label, its icon and its theme.
type Tile = { read panel: PanelName, read text: string, read icon: string, read theme: string }

local TILES: { Tile } = {
	{ panel = "Biomes", text = TEXTS.Biomes, icon = "Meadow", theme = "yellow" },
	{ panel = "Index", text = TEXTS.Index, icon = "Index", theme = "blue" },
	{ panel = "Settings", text = TEXTS.Settings, icon = "Settings", theme = "green" },
}
table.freeze(TILES)

local MorePanel = {}

-- The row where the tiles go, over the glass of `body`.
local function buildRow(body: Frame): Frame
	local row = Layers.frame("Row", PanelWindow.glass(body))
	row.ZIndex = Layers.Z.Text
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, PLACE.Gap)
	layout.Parent = row
	return row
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
	local row = buildRow(window.body)
	for index, tile in TILES do
		local button = Button.new(row, {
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
		button.instance.Name = `Open{tile.panel}`
		button.instance.LayoutOrder = index
		PanelMarks.attach(button.instance, { tile.panel }, trove)
	end
	-- A screen that grows, as a window does, shows outside what is in here.
	HudLayout.follow(parent, trove, function(compact: boolean)
		if not compact and ctx.PanelControls.current() == PANEL then
			ctx.PanelControls.close()
		end
	end)
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return MorePanel
