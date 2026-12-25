--!strict
-- Stature: how big the drawing of a beast in the world is and where it goes over the server's body: a
-- Legendary asleep is a colossus (Rules/ColossusRules).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local ColossusRules = require(ReplicatedStorage.Shared.Rules.ColossusRules)
local DrawingBox = require(script.Parent.DrawingBox)

export type Stature = {
	-- How far over the middle of its body the drawing reaches; 0 while there is none.
	top: number,
	-- How many times its size it is drawn, or was before somebody took it.
	grown: number,
	-- The scale of its drawing then, and how far over the middle of its body its pivot goes.
	scale: number,
	lift: number,
}

local Stature = {}

-- Where a drawing goes over its `body`.
function Stature.placeOf(stature: Stature, body: BasePart): CFrame
	return if stature.grown == 1 then body.CFrame else body.CFrame * CFrame.new(0, stature.lift, 0)
end

-- Measures how far over its body `drawing` reaches, upright as it was built.
function Stature.measure(stature: Stature, drawing: Model)
	local middle, size = drawing:GetBoundingBox()
	stature.top = middle.Y + size.Y / 2 - drawing:GetPivot().Y + stature.lift
end

-- Has the new `drawing` of a beast of `species` be a colossus if it is `asleep` and its species is one.
function Stature.grow(stature: Stature, drawing: Model, species: string?, asleep: boolean)
	stature.grown, stature.lift = 1, 0
	if asleep and species and BeastRegistry.has(species) then
		local box = DrawingBox.of(drawing)
		stature.grown = ColossusRules.scale(BeastRegistry.get(species).rarity, box.high - box.low)
		stature.scale = drawing:GetScale() * stature.grown
		drawing:ScaleTo(stature.scale)
		-- It grows from the ground up.
		stature.lift = -box.low.Y * (stature.grown - 1)
	end
end

return Stature
