--!strict
-- Sight: tells when the body of a drawing is seen. The engine takes a moment to show a mesh it has not shown
-- lately, even one it has, and shows a plain part at once: a face would be there before its body. That moment
-- only goes by while the body is on the screen, which a card in a closed window or scrolled away is not.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)

-- How often a body that is not on the screen is asked about.
local LOOK_SECONDS = 0.1

local Sight = {}

-- When each mesh was last known to be seen.
local seenAt: { [string]: number } = {}

-- The mesh `part` shows: one that is painted wears it.
local function meshOf(part: BasePart): string
	local coat = part:FindFirstChildOfClass("SpecialMesh")
	if coat then
		return coat.MeshId
	end
	return if part:IsA("MeshPart") then part.MeshId else part.Name
end

-- Whether `view` is somewhere inside what `clip` lets show.
local function isWithin(view: GuiObject, clip: GuiObject): boolean
	local from, to = view.AbsolutePosition, view.AbsolutePosition + view.AbsoluteSize
	local low, high = clip.AbsolutePosition, clip.AbsolutePosition + clip.AbsoluteSize
	return from.X <= high.X and to.X >= low.X and from.Y <= high.Y and to.Y >= low.Y
end

-- Whether `part` is in the world or in a window that shows it.
local function isOnScreen(part: BasePart): boolean
	if not part:IsDescendantOf(game) then
		return false
	end
	local view = part:FindFirstAncestorOfClass("ViewportFrame")
	local at: Instance? = view
	while view and at do
		if at:IsA("GuiObject") then
			if not at.Visible or (at.ClipsDescendants and not isWithin(view, at)) then
				return false
			end
		elseif at:IsA("LayerCollector") and not at.Enabled then
			return false
		end
		at = at.Parent
	end
	return true
end

-- Waits until `part`, whose mesh the engine has, is seen. Whether it is: not if it is gone before that.
function Sight.await(part: BasePart): boolean
	local mesh, shown = meshOf(part), 0
	while part.Parent do
		local last = seenAt[mesh]
		local isKnown = last ~= nil and os.clock() - last <= CreatureView.SeenLastsSeconds
		if not isOnScreen(part) then
			shown = 0
			task.wait(LOOK_SECONDS)
		elseif isKnown or shown >= CreatureView.FirstSeenSeconds then
			seenAt[mesh] = os.clock()
			return true
		else
			shown += task.wait()
		end
	end
	return false
end

return Sight
