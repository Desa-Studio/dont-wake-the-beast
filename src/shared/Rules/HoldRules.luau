--!strict
-- HoldRules: where a carried beast goes against its carrier's chest, and where the hands that hold it
-- go (decision D100).
local BeastLook = require(script.Parent.Parent.Config.BeastLook)

-- Everything in the space of the carrier's HumanoidRootPart. `beast` is the middle of the beast.
export type Hold = { read beast: CFrame, read left: Vector3, read right: Vector3 }

local LOOK = BeastLook.Hold
-- The beast lies across the chest.
local ACROSS = CFrame.Angles(0, math.rad(90), 0)

local HoldRules = {}

-- How a beast of `extents` studs, long along Z, is held: its side a little into the chest, so that
-- no light shows between them, and its belly on the forearms.
function HoldRules.pose(extents: Vector3): Hold
	local out = LOOK.BodyDepth + extents.X / 2 - LOOK.Overlap
	return table.freeze({
		beast = CFrame.new(0, LOOK.Forearm + extents.Y / 2, -out) * ACROSS,
		left = Vector3.new(-LOOK.HandSpread, LOOK.Forearm, -LOOK.HandDepth),
		right = Vector3.new(LOOK.HandSpread, LOOK.Forearm, -LOOK.HandDepth),
	})
end

-- How much an arm of one piece turns in its joint `shoulder` for its end to point at `target`, both
-- in the same space. `tip` is where that end is from the joint while it is not turned.
function HoldRules.aim(shoulder: CFrame, tip: Vector3, target: Vector3): CFrame
	return CFrame.fromRotationBetweenVectors(tip.Unit, shoulder:PointToObjectSpace(target).Unit)
end

return HoldRules
