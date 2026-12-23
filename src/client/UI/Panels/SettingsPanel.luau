--!strict
-- SettingsPanel: the sound, the music and the effects (decision D98). An empty window until R001-T110
-- fills it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local PanelWindow = require(script.Parent.PanelWindow)

local NAME = "SettingsPanel"
local PANEL: ClientContext.PanelName = "Settings"

local SettingsPanel = {}

-- Builds the screen under `parent`, the root of the panel layer, and returns its handle.
function SettingsPanel.build(
	parent: Instance,
	ctx: ClientContext.ClientContext
): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local window = PanelWindow.new(
		root,
		ctx,
		{ title = Copy.Panels.Settings, header = "blue", icon = "Settings", panel = PANEL },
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

return SettingsPanel
