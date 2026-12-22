--!strict
-- TutorialHint: says what the step of the tutorial in course asks for (decision D90). A skeleton until
-- R001-T108: it shows nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Layers = require(script.Parent.Parent.Primitives.Layers)

local NAME = "TutorialHint"

local TutorialHint = {}

-- Builds the screen under `parent`, the root of the HUD layer, and returns its handle.
function TutorialHint.build(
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

return TutorialHint
