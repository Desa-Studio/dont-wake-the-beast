--!strict
-- BirthRules: which beasts are seen coming to the world, and how big each is as it grows.
local Births = require(script.Parent.Parent.Config.Births)

local BirthRules = {}

-- Whether a beast born at `bornAt`, the attribute of its model, has just come at `now`.
function BirthRules.isNew(bornAt: unknown, now: number): boolean
	return type(bornAt) == "number" and now - bornAt <= Births.NewSeconds
end

-- Whether who looks along -Z sees what is `toward` them, near enough to notice how it comes.
function BirthRules.isSeen(toward: Vector3): boolean
	local ahead = -toward.Z
	return ahead > 0
		and toward.Magnitude <= Births.Studs
		and math.abs(toward.X) <= ahead * Births.Slope + Births.Margin
end

-- How big it is, as a share of its size, `share` of the way through: fast at first, a little over its size
-- and back to it.
function BirthRules.sizeAt(share: number): number
	if share >= 1 then
		return 1
	end
	local left = share - 1
	local over = Births.Overshoot
	local eased = 1 + (over + 1) * left ^ 3 + over * left ^ 2
	return Births.From + (1 - Births.From) * math.max(eased, 0)
end

return BirthRules
