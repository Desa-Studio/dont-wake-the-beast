--!strict
-- Blur: what the legs of a fast runner leave behind them: a trail on each shin, in a pale colour of
-- the leg. From some effort on there is more smear than leg, as in a cartoon.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Poses = require(ReplicatedStorage.Shared.Config.Poses)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

export type Blur = { read trails: { Trail }, read trove: Packages.Trove }

local LOOK = Poses.Blur
-- The legs of an R15 avatar and those of an R6 one.
local LEGS = table.freeze({ "LeftLowerLeg", "RightLowerLeg", "Left Leg", "Right Leg" })

local Blur = {}

local function mark(trove: Packages.Trove, part: BasePart, height: number): Attachment
	local made: Attachment = trove:Add(Instance.new("Attachment"))
	made.Name = "PoseBlur"
	made.Position = Vector3.new(0, height, 0)
	made.Parent = part
	return made
end

-- Puts a trail, still off, on each leg of `character`.
function Blur.take(character: Instance): Blur
	local trove, trails = Trove.new(), {}
	for _, name in LEGS do
		local leg = character:FindFirstChild(name)
		if leg and leg:IsA("BasePart") then
			local half = leg.Size.Y / 2
			local trail: Trail = trove:Add(Instance.new("Trail"))
			trail.Name = "PoseBlur"
			trail.Enabled = false
			trail.Attachment0 = mark(trove, leg, half * 0.6)
			trail.Attachment1 = mark(trove, leg, -half * 1.2)
			trail.Color = ColorSequence.new(leg.Color:Lerp(Color3.new(1, 1, 1), LOOK.Pale))
			trail.Transparency = NumberSequence.new(LOOK.Transparency, 1)
			trail.Lifetime = LOOK.Seconds
			trail.MinLength = 0
			trail.LightInfluence = 1
			trail.Parent = leg
			table.insert(trails, trail)
		end
	end
	return { trails = trails, trove = trove }
end

-- Shows the trails while the legs go with `effort`.
function Blur.show(blur: Blur, effort: number)
	local on = effort >= LOOK.From
	for _, trail in blur.trails do
		if trail.Enabled ~= on then
			trail.Enabled = on
		end
	end
end

function Blur.release(blur: Blur)
	blur.trove:Destroy()
end

return Blur
