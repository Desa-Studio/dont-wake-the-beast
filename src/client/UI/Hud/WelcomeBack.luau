--!strict
-- WelcomeBack: the notice of what the pen made while the player was away. Until R001-T042 builds it, it mounts an empty frame with its name, so App
-- already has its place in the order of the screens.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Layers = require(script.Parent.Parent.Primitives.Layers)

type ClientContext = ClientContext.ClientContext

local NAME = "WelcomeBack"

local WelcomeBack = {}

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function WelcomeBack.build(parent: Instance, _ctx: ClientContext): ClientContext.ScreenHandle
	local root = Layers.frame(NAME, parent)
	return {
		instance = root,
		destroy = function()
			root:Destroy()
		end,
	}
end

return WelcomeBack
