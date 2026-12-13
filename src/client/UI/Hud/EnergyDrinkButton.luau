--!strict
-- EnergyDrinkButton: the button that buys an Energy Drink and shows the time it has left. Until
-- R001-T055 builds it, it mounts an empty frame with its name, so App already has its place in the
-- order of the screens.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Layers = require(script.Parent.Parent.Primitives.Layers)

type ClientContext = ClientContext.ClientContext

local NAME = "EnergyDrinkButton"

local EnergyDrinkButton = {}

-- Builds the screen under `parent`, the root of its layer, and returns its handle.
function EnergyDrinkButton.build(parent: Instance, _ctx: ClientContext): ClientContext.ScreenHandle
	local root = Layers.frame(NAME, parent)
	return {
		instance = root,
		destroy = function()
			root:Destroy()
		end,
	}
end

return EnergyDrinkButton
