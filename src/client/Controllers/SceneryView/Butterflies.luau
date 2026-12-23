--!strict
-- Butterflies: the ones that flutter round the player in the stages Config/Scenery gives them, each over
-- its own bit of the field, which moves near the player when it is left behind. Two wings of one block
-- each; SceneryView says when they move.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Scenery)

type Butterfly = { read left: Part, read right: Part, read phase: number, home: Vector3? }

local WING = Vector3.new(0.7, 0.08, 0.9)
-- How far from the player one lives at most, how far it strays from there and how high it flies.
local REACH, STRAY, HEIGHT = 55, 6, 4.5
-- Turns of the wings per second, how far they open and how fast it goes round.
local FLAPS, OPEN, PACE = 3, 1.1, 0.7
-- The golden angle spreads their homes round the player.
local SPREAD = math.pi * (3 - math.sqrt(5))

local Butterflies = {}

local some: { Butterfly } = {}

local function wing(color: Color3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = "Wing"
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = color
	part.Size = WING
	part.Transparency = 1
	part.Parent = parent
	return part
end

-- Makes them under `parent`, out of sight until they fly.
function Butterflies.build(parent: Instance)
	table.clear(some)
	for index = 1, Config.Butterflies.Count do
		local color = Config.Butterflies.Colors[(index - 1) % #Config.Butterflies.Colors + 1]
		table.insert(some, {
			left = wing(color, parent),
			right = wing(color, parent),
			phase = index * 1.7,
		})
	end
end

-- Puts one near `place`, on its own side of it.
local function homeNear(place: Vector3, index: number): Vector3
	local angle, away = index * SPREAD, REACH * math.sqrt((index - 0.5) / #some)
	return Vector3.new(place.X + away * math.cos(angle), 0, place.Z + away * math.sin(angle))
end

-- Draws them as they are at `elapsed` seconds round someone at `place`, or away in a stage without any.
function Butterflies.fly(place: Vector3, stage: string?, elapsed: number)
	local shown = stage ~= nil and Config.Butterflies.Stages[stage] == true
	for index, one in some do
		if not shown then
			one.home = nil
			one.left.Transparency, one.right.Transparency = 1, 1
			continue
		end
		local home = one.home or homeNear(place, index)
		if one.home == nil or (home - place * Vector3.new(1, 0, 1)).Magnitude > 2 * REACH then
			home = homeNear(place, index)
			one.home = home
			one.left.Transparency, one.right.Transparency = 0, 0
		end
		local turn = elapsed * PACE + one.phase
		local at = home
			+ Vector3.new(
				STRAY * math.sin(turn),
				HEIGHT + 1.5 * math.sin(turn * 2.3),
				STRAY * math.sin(2 * turn)
			)
		local ahead = Vector3.new(math.cos(turn), 0, 2 * math.cos(2 * turn))
		local body = CFrame.lookAt(at, at + ahead)
		local fold = OPEN * math.sin(elapsed * FLAPS * 2 * math.pi + one.phase)
		one.left.CFrame = body * CFrame.Angles(0, 0, -fold) * CFrame.new(-WING.X / 2, 0, 0)
		one.right.CFrame = body * CFrame.Angles(0, 0, fold) * CFrame.new(WING.X / 2, 0, 0)
	end
end

return Butterflies
