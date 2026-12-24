--!strict
-- Overhead: what holds, under the PlayerGui, the BillboardGuis that a screen floats over the world. The
-- engine empties the PlayerGui when the character spawns again, plain folders too, and leaves only the
-- ScreenGuis that say so: without this the marks and labels were gone after the first death.
local Overhead = {}

-- An empty holder named `name`, without a parent.
function Overhead.new(name: string): ScreenGui
	local holder = Instance.new("ScreenGui")
	holder.Name = name
	holder.ResetOnSpawn = false
	return holder
end

return Overhead
