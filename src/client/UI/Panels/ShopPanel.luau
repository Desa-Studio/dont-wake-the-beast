--!strict
-- ShopPanel: the shop: the Speed ladder, the passes, the coins and the helpers (decision D85). A
-- skeleton until R001-T082: it shows nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Layers = require(script.Parent.Parent.Primitives.Layers)

local NAME = "ShopPanel"

local ShopPanel = {}

-- Builds the screen under `parent`, the root of the panel layer, and returns its handle.
function ShopPanel.build(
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

return ShopPanel
