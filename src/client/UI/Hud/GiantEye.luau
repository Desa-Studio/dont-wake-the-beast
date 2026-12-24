--!strict
-- GiantEye: the eye of the giant beside its bar (spec 007, G1): it opens as the giant wakes up and shuts as
-- it gets calm, so that who does not read knows how it goes. Two lids slide over it.
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)

local LOOK = Theme.Giant.Eye
local CENTER = Vector2.new(0.5, 0.5)

export type Handle = {
	read instance: Frame,
	-- Moves the lids towards `open`, from 0 to 1, in `seconds`; without them, at once.
	read setOpen: (open: number, seconds: number?) -> (),
}

local GiantEye = {}

-- A frame of `size`, in shares, in the middle of `parent`, with its corners round.
local function disc(parent: Frame, name: string, size: UDim2, colors: ColorSequence?): Frame
	local frame = Layers.frame(name, parent)
	frame.AnchorPoint = CENTER
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = size
	frame.BackgroundTransparency = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = frame
	if colors then
		Layers.paint(frame, colors)
	end
	return frame
end

local function buildIris(ball: Frame)
	local iris = disc(ball, "Iris", UDim2.fromScale(LOOK.IrisSize, LOOK.IrisSize), LOOK.Iris)
	Layers.stroke(iris, LOOK.Outline, 2)
	local pupil = disc(iris, "Pupil", UDim2.fromScale(LOOK.PupilSize.X, LOOK.PupilSize.Y))
	pupil.BackgroundColor3 = LOOK.Pupil
	local glint = disc(iris, "Glint", UDim2.fromScale(LOOK.Glint, LOOK.Glint))
	glint.Position = UDim2.fromScale(0.3, 0.28)
	glint.BackgroundColor3 = Color3.new(1, 1, 1)
end

-- A lid that hangs from the edge `y`, 0 for the top, of what clips it.
local function lidOf(clip: Instance, name: string, y: number): Frame
	local lid = Layers.frame(name, clip)
	lid.AnchorPoint = Vector2.new(0, y)
	lid.Position = UDim2.fromScale(0, y)
	lid.Size = UDim2.fromScale(1, 0.5)
	lid.BackgroundTransparency = 0
	lid.ZIndex = Layers.Z.Gloss
	Layers.paint(lid, LOOK.Lid, if y == 0 then 90 else -90)
	Layers.stroke(lid, LOOK.Outline, 2)
	return lid
end

-- Makes the eye, shut, in `parent`; its side is the caller's to give.
function GiantEye.new(parent: Instance): Handle
	local root = Layers.frame("Eye", nil)
	local ball = disc(root, "Ball", UDim2.fromScale(1, 1), LOOK.White)
	Layers.stroke(ball, LOOK.Outline, LOOK.Stroke)
	-- A group clips to round corners; a frame does not.
	local clip = Instance.new("CanvasGroup")
	clip.Name = "Clip"
	clip.BackgroundTransparency = 1
	clip.Size = UDim2.fromScale(1, 1)
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = clip
	clip.Parent = ball
	local holder = Layers.frame("Holder", clip)
	holder.Size = UDim2.fromScale(1, 1)
	buildIris(holder)
	local top, bottom = lidOf(clip, "Top", 0), lidOf(clip, "Bottom", 1)
	root.Parent = parent
	local shown = 0
	return table.freeze({
		instance = root,
		setOpen = function(open: number, seconds: number?)
			local step = if seconds then math.min(1, seconds / LOOK.Follow) else 1
			shown += (math.clamp(open, 0, 1) - shown) * step
			-- The upper lid does most of the way.
			local covered = 1 - shown * LOOK.Widest
			top.Size = UDim2.fromScale(1, covered * 0.68)
			bottom.Size = UDim2.fromScale(1, covered * 0.36)
			root:SetAttribute("Open", shown)
		end,
	})
end

return GiantEye
