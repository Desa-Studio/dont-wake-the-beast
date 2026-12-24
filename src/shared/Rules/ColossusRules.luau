--!strict
-- ColossusRules: how many times its size a sleeping beast is drawn: a Legendary is a colossus until somebody gets
-- it (spec 007, J4, H22). Only the drawing grows: it is captured from as near as any other.
local Trip = require(script.Parent.Parent.Config.Trip)
local Wonders = require(script.Parent.Parent.Config.Wonders)

local COLOSSUS = Wonders.Colossus

local ColossusRules = {}

-- Returns how many times its size a sleeping beast of `rarity` whose drawing takes `size` is drawn: 1 for
-- all but a Legendary. A wide one grows less: whoever comes by its narrow side reaches it from outside.
function ColossusRules.scale(rarity: string, size: Vector3): number
	if rarity ~= "Legendary" then
		return 1
	end
	local side = math.min(size.X, size.Z) / 2
	return math.clamp((Trip.CaptureDistance - COLOSSUS.Clear) / side, 1, COLOSSUS.Times)
end

return ColossusRules
