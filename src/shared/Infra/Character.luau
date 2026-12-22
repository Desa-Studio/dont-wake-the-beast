--!strict
-- Character: where a player's character stands. A dead one stands nowhere, though its root lies in
-- the world until the next one comes.
local Character = {}

-- The position of the character `root` belongs to while it lives, or nil.
function Character.livingPosition(root: BasePart?): Vector3?
	local model = root and root.Parent
	local humanoid = model and model:FindFirstChildOfClass("Humanoid")
	return if root and humanoid and humanoid.Health > 0 then root.Position else nil
end

return Character
