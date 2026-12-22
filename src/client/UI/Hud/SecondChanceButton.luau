--!strict
-- SecondChanceButton: offers to save the beast that woke up while the escape window is open (decision
-- D89). A skeleton until R001-T108: it shows nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Layers = require(script.Parent.Parent.Primitives.Layers)

local NAME = "SecondChanceButton"

local SecondChanceButton = {}

-- Builds the screen under `parent`, the root of the HUD layer, and returns its handle.
function SecondChanceButton.build(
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

return SecondChanceButton
