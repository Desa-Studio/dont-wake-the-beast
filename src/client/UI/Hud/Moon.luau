--!strict
-- Moon: the sleeping moon of the clock of the night (spec 007, J1): a round face with its eyes shut over
-- rays that turn. While the night is about to fall it turns red, grows and beats.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local MoonBall = require(ReplicatedFirst.First.MoonBall)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Assets = require(script.Parent.Parent.Assets)
local Motion = require(script.Parent.Parent.Motion)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)

local LOOK = Theme.Night.Moon
local CENTER = Vector2.new(0.5, 0.5)

export type Face = Theme.MoonFace

export type Handle = {
	read instance: Frame,
	read setFace: (face: Face) -> (),
	-- Whether the night is about to fall: it grows and beats, whatever its face.
	read setAlarm: (on: boolean) -> (),
}

local Moon = {}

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
	local ball, skin = MoonBall.new(root)
	ball.ZIndex = Layers.Z.Sticker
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
