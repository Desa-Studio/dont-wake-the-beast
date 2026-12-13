--!strict
-- CartHud: the cage bar of the player's cart and its buttons to take it out, park it and repair it
-- (decision D77). Until R001-T064 builds it, it mounts an empty frame with its name, so App already
-- has its place in the order of the screens.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Layers = require(script.Parent.Parent.Primitives.Layers)

type ClientContext = ClientContext.ClientContext

local NAME = "CartHud"

local CartHud = {}

-- Builds the screen under `parent`, the root of its layer, and returns its handle.
function CartHud.build(parent: Instance, _ctx: ClientContext): ClientContext.ScreenHandle
	local root = Layers.frame(NAME, parent)
	return {
		instance = root,
		destroy = function()
			root:Destroy()
		end,
	}
end

return CartHud
