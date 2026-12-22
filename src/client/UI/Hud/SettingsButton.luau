--!strict
-- SettingsButton: opens the settings from the HUD. A skeleton until R001-T110: it shows nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Layers = require(script.Parent.Parent.Primitives.Layers)

local NAME = "SettingsButton"

local SettingsButton = {}

-- Builds the screen under `parent`, the root of the HUD layer, and returns its handle.
function SettingsButton.build(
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

return SettingsButton
