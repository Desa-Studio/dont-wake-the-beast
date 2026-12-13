--!strict
-- CoinsCounter: the HUD counter of the player's coins, which counts up to a new balance. Until R001-T042 builds it, it mounts an empty frame with its name, so App
-- already has its place in the order of the screens.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Layers = require(script.Parent.Parent.Primitives.Layers)

type ClientContext = ClientContext.ClientContext

local NAME = "CoinsCounter"

local CoinsCounter = {}

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function CoinsCounter.build(parent: Instance, _ctx: ClientContext): ClientContext.ScreenHandle
	local root = Layers.frame(NAME, parent)
	return {
		instance = root,
		destroy = function()
			root:Destroy()
		end,
	}
end

return CoinsCounter
