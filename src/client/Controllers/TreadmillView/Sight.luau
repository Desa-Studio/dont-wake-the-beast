--!strict
-- Sight: a beast is as tall as three players: when it stands between the camera and the player, who comes
-- home or appears in front of it, it turns to glass, and back again.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Looks = require(ReplicatedStorage.Shared.Config.TreadmillLooks)
local Drawing = require(script.Parent.Drawing)

type Drawing = Drawing.Drawing

-- How much one treadmill shows: 0 whole, up to Config/TreadmillLooks.Glass. Its parts and how high it is.
export type Sight = { read parts: { BasePart }, read height: number, glass: number }

-- The tall part of a beast, from the middle of its base: the arms and the belt in front of it are low.
local HALF_WIDTH = 4.7
local FAR, NEAR = -7, -1
-- How many times over it changes from whole to glass per second.
local PACE = 5

local Sight = {}

-- Measures `drawing`, which was just built.
function Sight.of(drawing: Drawing): Sight
	local parts: { BasePart } = {}
	local height = 0
	for _, part in drawing.instance:GetChildren() do
		if part:IsA("BasePart") then
			table.insert(parts, part)
			local at = drawing.origin:PointToObjectSpace(part.Position)
			height = math.max(height, at.Y + part.Size.Y / 2)
		end
	end
	return { parts = parts, height = height, glass = 0 }
end

-- The shares of the way from `from` to `to`, in one axis, that lie between `low` and `high`.
local function between(from: number, to: number, low: number, high: number): (number, number)
	local way = to - from
	if math.abs(way) < 1e-6 then
		if from < low or from > high then
			return 1, 0
		end
		return 0, 1
	end
	local a, b = (low - from) / way, (high - from) / way
	return math.min(a, b), math.max(a, b)
end

-- Whether the beast of `drawing` stands between `eye`, the camera, and `player`.
function Sight.isBetween(sight: Sight, drawing: Drawing, eye: Vector3, player: Vector3): boolean
	local from = drawing.origin:PointToObjectSpace(eye)
	local to = drawing.origin:PointToObjectSpace(player)
	local x0, x1 = between(from.X, to.X, -HALF_WIDTH, HALF_WIDTH)
	local y0, y1 = between(from.Y, to.Y, 0, sight.height)
	local z0, z1 = between(from.Z, to.Z, FAR, NEAR)
	return math.max(x0, y0, z0, 0) < math.min(x1, y1, z1, 1)
end

-- Goes on turning `sight` to glass, or back, for `seconds`.
function Sight.step(sight: Sight, isGlass: boolean, seconds: number)
	local goal = if isGlass then Looks.Glass else 0
	if sight.glass == goal then
		return
	end
	local step = PACE * seconds
	sight.glass = if goal > sight.glass
		then math.min(sight.glass + step, goal)
		else math.max(sight.glass - step, goal)
	for _, part in sight.parts do
		part.LocalTransparencyModifier = sight.glass
		-- The picture of a belt does not follow its block.
		local picture = part:FindFirstChildOfClass("Texture")
		if picture then
			picture.LocalTransparencyModifier = sight.glass
		end
	end
end

return Sight
