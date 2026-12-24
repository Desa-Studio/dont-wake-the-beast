--!strict
-- Arrow: the neon arrow of the tutorial, a flat one that hangs over its target pointing down and
-- always faces the camera. One arrow, made once; its pivot is its tip.
local Theme = require(script.Parent.Parent.Parent.UI.Theme)

local ARROW = Theme.Guide.Arrow
local NAME = "TutorialArrow"
-- The share of its size that must change for the arrow to be resized: a resize touches every part.
local SIZE_STEP = 0.05

export type Handle = {
	-- Puts the tip at `position`, facing `camera`, `scale` times its size.
	read place: (position: Vector3, camera: Vector3, scale: number) -> (),
	read setShown: (shown: boolean) -> (),
	read destroy: () -> (),
}

local Arrow = {}

local function dress(part: BasePart, name: string, parent: Model)
	part.Name = name
	part.Material = Enum.Material.Neon
	part.Color = ARROW.Color
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Parent = parent
end

-- The arrow with its tip at the origin, wide along Z. A wedge has its right angle at the bottom of
-- its back: upside down, the two halves of the head meet at the middle.
local function build(): Model
	local model = Instance.new("Model")
	model.Name = NAME
	local half = Vector3.new(ARROW.Thick, ARROW.Head.Y, ARROW.Head.X / 2)
	local side = CFrame.new(0, half.Y / 2, half.Z / 2) * CFrame.Angles(math.pi, 0, 0)
	for index, turn in { 0, math.pi } do
		local wedge = Instance.new("WedgePart")
		wedge.Size = half
		wedge.CFrame = CFrame.Angles(0, turn, 0) * side
		dress(wedge, `Head{index}`, model)
	end
	local shaft = Instance.new("Part")
	shaft.Size = Vector3.new(ARROW.Thick, ARROW.Shaft.Y, ARROW.Shaft.X)
	shaft.CFrame = CFrame.new(0, ARROW.Head.Y + ARROW.Shaft.Y / 2, 0)
	dress(shaft, "Shaft", model)
	model.WorldPivot = CFrame.identity
	-- The dark edge is what reads against the sky and the sand.
	local edge = Instance.new("Highlight")
	edge.Name = "Edge"
	edge.FillColor = ARROW.Color
	edge.FillTransparency = 0.25
	edge.OutlineColor = ARROW.Outline
	edge.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	edge.Parent = model
	return model
end

-- Makes the arrow, hidden, for `parent`.
function Arrow.new(parent: Instance): Handle
	local model = build()
	local size = 1
	return table.freeze({
		place = function(position: Vector3, camera: Vector3, scale: number)
			if math.abs(scale - size) > SIZE_STEP * size then
				size = scale
				model:ScaleTo(scale)
			end
			local toCamera = camera - position
			-- Its flat side, X, turns to the camera.
			local yaw = math.atan2(-toCamera.Z, toCamera.X)
			model:PivotTo(CFrame.new(position) * CFrame.Angles(0, yaw, 0))
		end,
		setShown = function(shown: boolean)
			local wanted = if shown then parent else nil
			if model.Parent ~= wanted then
				model.Parent = wanted
			end
		end,
		destroy = function()
			model:Destroy()
		end,
	})
end

return Arrow
