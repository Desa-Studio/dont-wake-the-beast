--!strict
-- CollectionPanel: the species and mutations the player delivered, biome by biome, and the reward of
-- each one (decision D95). A skeleton until R001-T094: it shows nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Layers = require(script.Parent.Parent.Primitives.Layers)

local NAME = "CollectionPanel"

local CollectionPanel = {}

-- Builds the screen under `parent`, the root of the panel layer, and returns its handle.
function CollectionPanel.build(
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

return CollectionPanel
