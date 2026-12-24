--!strict
-- Finger: the finger somebody puts at their lips to ask for silence. No avatar has fingers, and a whole
-- hand there hides the face: the hand stays under the chin and this goes up from it. It is no part of the
-- character: the server knows nothing of it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Poses = require(ReplicatedStorage.Shared.Config.Poses)

export type Finger = {
	read head: BasePart?,
	read hand: BasePart?,
	read parent: Instance?,
	-- Made the first time it shows.
	part: Part?,
}

local LOOK = Poses.Sneak
-- The hand of an R15 avatar and the arm of an R6 one.
local HANDS = table.freeze({ "RightHand", "Right Arm" })

local Finger = {}

local function partOf(character: Instance, name: string): BasePart?
	local found = character:FindFirstChild(name)
	return if found and found:IsA("BasePart") then found else nil
end

-- The finger of `character`, not shown yet; it will be drawn under `parent`.
function Finger.take(character: Instance, parent: Instance?): Finger
	return {
		head = partOf(character, "Head"),
		hand = partOf(character, HANDS[1]) or partOf(character, HANDS[2]),
		parent = parent,
		part = nil,
	}
end

local function build(hand: BasePart): Part
	local part = Instance.new("Part")
	part.Name = "Finger"
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = hand.Material
	part.Color = hand.Color
	part.Size = LOOK.FingerSize
	return part
end

-- Shows `finger` before the lips, as long as `share` says, from 0, none, to 1.
function Finger.show(finger: Finger, share: number)
	local head, hand = finger.head, finger.hand
	local part = finger.part
	if share <= 0 or head == nil or hand == nil or finger.parent == nil then
		if part and part.Parent then
			part.Parent = nil
		end
		return
	end
	local made = part or build(hand)
	finger.part = made
	local size = head.Size
	local long = LOOK.FingerSize.Y * share
	-- It grows from the hand, under the chin, up to over the mouth.
	local base = Vector3.new(0, -size.Y * LOOK.FingerBase, -size.Z / 2 - LOOK.FingerSize.Z)
	made.Size = Vector3.new(LOOK.FingerSize.X, long, LOOK.FingerSize.Z)
	made.CFrame = head.CFrame * CFrame.new(base + Vector3.new(0, long / 2, 0))
	if made.Parent == nil then
		made.Parent = finger.parent
	end
end

function Finger.release(finger: Finger)
	if finger.part then
		finger.part:Destroy()
		finger.part = nil
	end
end

return Finger
