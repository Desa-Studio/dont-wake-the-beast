--!strict
-- WeightIndicator: how the load the player carries compares with the way home: reach, tight or
-- heavy. Today an empty frame: R001-T031 builds it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Layers = require(script.Parent.Parent.Primitives.Layers)

type ClientContext = ClientContext.ClientContext

local NAME = "WeightIndicator"

local WeightIndicator = {}

-- Builds the screen under `parent`, the root of the HUD layer.
function WeightIndicator.build(parent: Instance, _ctx: ClientContext): ClientContext.ScreenHandle
	local root = Layers.frame(NAME, parent)
	return {
		instance = root,
		destroy = function()
			root:Destroy()
		end,
	}
end

return WeightIndicator
