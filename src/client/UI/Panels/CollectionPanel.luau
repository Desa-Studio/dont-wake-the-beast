--!strict
-- CollectionPanel: the species and mutations the player delivered, biome by biome, and the reward of
-- each one (decision D95). An empty window until R001-T094 fills it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local PanelWindow = require(script.Parent.PanelWindow)

local NAME = "CollectionPanel"
local PANEL: ClientContext.PanelName = "Index"

local CollectionPanel = {}

-- Builds the screen under `parent`, the root of the panel layer, and returns its handle.
function CollectionPanel.build(
	parent: Instance,
	ctx: ClientContext.ClientContext
): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local window = PanelWindow.new(
		root,
		ctx,
		{ title = Copy.Panels.Index, header = "blue", icon = "Index", panel = PANEL },
		trove
	)
	PanelWindow.glass(window.body)
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return CollectionPanel
