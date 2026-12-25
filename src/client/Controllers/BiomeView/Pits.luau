--!strict
-- Pits: what makes a pothole read as a hole from afar and on a phone (spec 011, AH): near black inside, a wall
-- of dark earth round it, the ground dug up around and three clods that stand on its edge. The server's part
-- is the wall; the rest goes over it and under it. The same pothole gets the same on every client.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BiomeLooks = require(ReplicatedStorage.Shared.Config.BiomeLooks)

-- One block of a pothole; `unlit` for the bottom, which no sky shines on.
export type Block = {
	read name: string,
	read at: CFrame,
	read size: Vector3,
	read color: Color3,
	read unlit: boolean,
}

local DEEP = Color3.fromRGB(10, 6, 8)
-- How much of the wall shows on each side of the bottom, in studs, and the share of a narrow one at most.
local WALL, WALL_SHARE = 0.6, 0.2
-- The tops: that of the bottom, over the server's part, and that of the dug earth, under it and over the floor.
-- The earth of two potholes may overlap: each is at a height of its own, so that they do not flicker.
local DEEP_TOP, DEEP_THICKNESS = 0.17, 0.04
local RIM_TOP, RIM_THICKNESS = { from = 0.055, to = 0.09 }, 0.05
-- A pothole narrower than this, cut by a wall, has less earth: it trips less.
local WHOLE = 6
-- How far the dug earth reaches past the pothole, across it and along it, and how it is turned: its edge is
-- not straight.
local RIM_REACH, RIM_TURN = Vector3.new(1.2, 0, 1.4), { from = 3, to = 5 }
-- How deep in the ground a clod sits, a small one less.
local CLOD_ROOT = 0.05

local Pits = {}

-- A clod of `look` over `at`, turned `turn` degrees.
local function clodAt(
	rng: Random,
	look: BiomeLooks.HoleLook,
	at: Vector3,
	size: Vector3,
	turn: number
): Block
	local place = Vector3.new(at.X, size.Y / 2 - math.min(CLOD_ROOT, size.Y / 4), at.Z)
	return {
		name = "Clod",
		at = CFrame.new(place) * CFrame.Angles(0, math.rad(turn), 0),
		size = size,
		color = look.Clod:Lerp(look.Rim, rng:NextNumber()),
		unlit = false,
	}
end

-- A thick clod for a corner.
local function cornerSize(rng: Random): Vector3
	return Vector3.new(rng:NextNumber(1.8, 2.6), rng:NextNumber(0.7, 1.2), rng:NextNumber(1.4, 2))
end

-- A long low one for a side.
local function sideSize(rng: Random): Vector3
	return Vector3.new(
		rng:NextNumber(2.4, 3.6),
		rng:NextNumber(0.45, 0.7),
		rng:NextNumber(0.9, 1.2)
	)
end

-- What to draw of `hole`, the server's part, in `look`.
function Pits.of(hole: BasePart, look: BiomeLooks.HoleLook): { Block }
	local middle, size = hole.Position * Vector3.new(1, 0, 1), hole.Size
	local rng = Random.new(math.floor(middle.X * 7 + middle.Z * 13))
	local flip = if rng:NextNumber() < 0.5 then 1 else -1
	local side = if rng:NextNumber() < 0.5 then 1 else -1
	local wall, share = math.min(WALL, size.X * WALL_SHARE), math.min(size.X / WHOLE, 1)
	local corner = Vector3.new(flip * math.max(size.X / 2 - WALL, 0), 0, size.Z / 2 - 0.1)
	local beside = Vector3.new(
		-side * flip * size.X * rng:NextNumber(0.05, 0.25),
		0,
		-side * (size.Z / 2 + 0.3)
	)
	local rimTurn = math.rad(share * flip * rng:NextNumber(RIM_TURN.from, RIM_TURN.to))
	local rim = Vector3.new(size.X, RIM_THICKNESS, size.Z) + RIM_REACH * share
	local rimTop = rng:NextNumber(RIM_TOP.from, RIM_TOP.to)
	return {
		{
			name = "Rim",
			at = CFrame.new(middle + Vector3.yAxis * (rimTop - RIM_THICKNESS / 2))
				* CFrame.Angles(0, rimTurn, 0),
			size = rim,
			color = look.Rim,
			unlit = false,
		},
		{
			name = "Deep",
			at = CFrame.new(middle + Vector3.yAxis * (DEEP_TOP - DEEP_THICKNESS / 2)),
			size = Vector3.new(size.X - 2 * wall, DEEP_THICKNESS, size.Z - 2 * WALL),
			color = DEEP,
			unlit = true,
		},
		clodAt(
			rng,
			look,
			middle + corner * Vector3.new(1, 0, -1),
			cornerSize(rng) * share,
			flip * rng:NextNumber(20, 50)
		),
		clodAt(
			rng,
			look,
			middle + corner * Vector3.new(-1, 0, 1),
			cornerSize(rng) * share,
			flip * rng:NextNumber(20, 50)
		),
		clodAt(rng, look, middle + beside, sideSize(rng) * share, rng:NextNumber(-12, 12)),
	}
end

return Pits
