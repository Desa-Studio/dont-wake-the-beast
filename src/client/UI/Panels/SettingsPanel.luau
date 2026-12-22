--!strict
-- SettingsPanel: the sound, the music and the effects (decision D98). A skeleton until R001-T110: it
-- shows nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Layers = require(script.Parent.Parent.Primitives.Layers)

local NAME = "SettingsPanel"

local SettingsPanel = {}

-- Builds the screen under `parent`, the root of the panel layer, and returns its handle.
function SettingsPanel.build(
	parent: Instance,
	_ctx: ClientContext.ClientContext
): ClientContext.ScreenHandle
	local root = Layers.frame(NAME, nil)
	root.Visible = false
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			root:Destroy()
		end,
	})
end

return SettingsPanel
