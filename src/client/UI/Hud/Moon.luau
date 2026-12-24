--!strict
-- Moon: the sleeping moon of the clock of the night (spec 007, J1): a round face with its eyes shut over
-- rays that turn. While the night is about to fall it turns red, grows and beats.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Assets = require(script.Parent.Parent.Assets)
local Motion = require(script.Parent.Parent.Motion)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)

local LOOK = Theme.Night.Moon
local CENTER = Vector2.new(0.5, 0.5)
-- Its craters: where the middle of each is and how wide, in shares of the moon.
local CRATERS = { { 0.24, 0.27, 0.16 }, { 0.78, 0.68, 0.2 }, { 0.68, 0.2, 0.1 } }
-- Its shut eyes and its mouth: x, y, width, height and turn.
local FACE = {
	{ 0.31, 0.52, 0.2, 0.07, 14 },
	{ 0.69, 0.52, 0.2, 0.07, -14 },
	{ 0.5, 0.7, 0.12, 0.1, 0 },
}
table.freeze(CRATERS)
table.freeze(FACE)

export type Face = Theme.MoonFace

export type Handle = {
	read instance: Frame,
	read setFace: (face: Face) -> (),
	-- Whether the night is about to fall: it grows and beats, whatever its face.
	read setAlarm: (on: boolean) -> (),
}

local Moon = {}

-- A round frame of `color` in `parent`, its middle at the share `x`, `y` of it.
local function dot(parent: Frame, name: string, place: { number }, color: Color3): Frame
	local frame = Layers.frame(name, nil)
	frame.AnchorPoint = CENTER
	frame.Position = UDim2.fromScale(place[1], place[2])
	frame.Size = UDim2.fromScale(place[3], place[4] or place[3])
	frame.Rotation = place[5] or 0
	frame.BackgroundTransparency = 0
	frame.BackgroundColor3 = color
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = frame
	frame.Parent = parent
	return frame
end

local function buildRays(root: Frame, trove: Packages.Trove): ImageLabel
	local rays = Instance.new("ImageLabel")
	rays.Name = "Rays"
	rays.BackgroundTransparency = 1
	rays.Image = Assets.Textures.Sunburst
	rays.ImageColor3 = LOOK.Faces.Moon.Rays
	rays.ImageTransparency = LOOK.RaysFade
	rays.AnchorPoint = CENTER
	rays.Position = UDim2.fromScale(0.5, 0.5)
	rays.Size = UDim2.fromScale(LOOK.Rays, LOOK.Rays)
	rays.Parent = root
	local stopSpin = Motion.spin(rays)
	trove:Add(function()
		stopSpin()
	end)
	return rays
end

-- The ball with its craters and its face; returns what colours it.
local function buildBall(root: Frame): (Frame, UIGradient)
	local ball = dot(root, "Ball", { 0.5, 0.5, 1 }, Color3.new(1, 1, 1))
	ball.ZIndex = Layers.Z.Sticker
	Layers.stroke(ball, LOOK.Ink, LOOK.Outline)
	local skin = Instance.new("UIGradient")
	skin.Color = LOOK.Faces.Moon.Skin
	skin.Rotation = 60
	skin.Parent = ball
	for _, place in CRATERS do
		dot(ball, "Crater", place, LOOK.Crater).BackgroundTransparency = LOOK.CraterFade
	end
	for _, place in FACE do
		dot(ball, "Face", place, LOOK.Ink)
	end
	return ball, skin
end

-- Builds the moon in `parent`, which places it; `trove` owns it.
function Moon.new(parent: Frame, trove: Packages.Trove): Handle
	local root: Frame = trove:Add(Layers.frame("Moon", nil))
	root.AnchorPoint = CENTER
	root.Size = UDim2.fromOffset(LOOK.Size, LOOK.Size)
	root.Rotation = LOOK.Tilt
	root.ZIndex = Layers.Z.Sticker
	-- One scale grows it and another, inside, beats.
	local grown = Instance.new("UIScale")
	grown.Parent = root
	local rays = buildRays(root, trove)
	local ball, skin = buildBall(root)
	local beat = Instance.new("UIScale")
	beat.Parent = ball
	root:SetAttribute("Alarm", false)
	root:SetAttribute("Face", "Moon")
	root.Parent = parent

	local holder: Pulse.Holder = { stopPulse = nil }
	trove:Add(function()
		Pulse.toggle(holder, beat, false)
	end)
	local grow: Tween = trove:Add(TweenService:Create(grown, LOOK.Grow, { Scale = LOOK.Grown }))
	local shrink: Tween = trove:Add(TweenService:Create(grown, LOOK.Grow, { Scale = 1 }))
	local function paint(face: Face)
		if root:GetAttribute("Face") == face then
			return
		end
		root:SetAttribute("Face", face)
		local look = LOOK.Faces[face]
		skin.Color, rays.ImageColor3 = look.Skin, look.Rays
	end
	return table.freeze({
		instance = root,
		setFace = paint,
		setAlarm = function(on: boolean)
			if root:GetAttribute("Alarm") == on then
				return
			end
			root:SetAttribute("Alarm", on)
			Pulse.toggle(holder, beat, on)
			if on then
				grow:Play()
			else
				shrink:Play()
			end
		end,
	})
end

return Moon
