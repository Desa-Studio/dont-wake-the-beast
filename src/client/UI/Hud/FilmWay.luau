--!strict
-- FilmWay: from which side a film sees what it is about. The way of a film (Film.Way) goes round a place, and
-- the pieces of the map stand where they stand: a cone of lava can be right in front of the beast. It turns
-- the whole way round the place until nothing hides it, and otherwise to where the least does.
local Film = require(script.Parent.Film)

type Way = Film.Way

-- How many degrees round it looks, from the way as it is on: the nearest sides first.
local TURNS = table.freeze({ 0, 45, -45, 90, -90, 135, -135, 180 })
-- When of the film it looks, as shares of it.
local SHARES = table.freeze({ 0, 0.25, 0.5, 0.75, 1 })
-- The sides of a beast from its middle, in studs, and how much of the line to it counts: what is over it or
-- against it does not hide it.
local SIDES = table.freeze({ -6, 0, 6 })
local REACH = 0.8

local AXES = table.freeze({ Vector3.xAxis, Vector3.yAxis, Vector3.zAxis })

local FilmWay = {}

-- Whether the line between `from` and `to`, as the box of `size` around the origin has them, goes into it.
local function crosses(from: Vector3, to: Vector3, size: Vector3): boolean
	local enters, leaves = 0, 1
	for _, axis in AXES do
		local start, along, half = from:Dot(axis), (to - from):Dot(axis), size:Dot(axis) / 2
		if math.abs(along) < 1e-6 then
			if math.abs(start) > half then
				return false
			end
			continue
		end
		local one, other = (-half - start) / along, (half - start) / along
		enters = math.max(enters, math.min(one, other))
		leaves = math.min(leaves, math.max(one, other))
	end
	return enters <= leaves
end

-- How many times one of `parts` is before the beast at `at` in a film that goes `way`. It stops at `most`: a
-- side as bad as that is not taken.
local function hidden(at: Vector3, way: Way, parts: { BasePart }, most: number): number
	local count = 0
	for _, share in SHARES do
		local camera = Film.cameraAt(at, share, way)
		for _, side in SIDES do
			local goal = at + Vector3.yAxis * way.Look + camera.RightVector * side
			local to = camera.Position:Lerp(goal, REACH)
			for _, part in parts do
				local place = part.CFrame
				if
					crosses(
						place:PointToObjectSpace(camera.Position),
						place:PointToObjectSpace(to),
						part.Size
					)
				then
					count += 1
					if count >= most then
						return count
					end
				end
			end
		end
	end
	return count
end

-- Returns `way`, turned round `at` as little as it takes for none of `parts`, the pieces around, to hide it.
function FilmWay.clear(at: Vector3, way: Way, parts: { BasePart }): Way
	local best, least = way, math.huge
	for _, turn in TURNS do
		local turned: Way = {
			From = way.From + turn,
			To = way.To + turn,
			Far = way.Far,
			Near = way.Near,
			Height = way.Height,
			Look = way.Look,
		}
		local count = hidden(at, turned, parts, least)
		if count < least then
			best, least = turned, count
		end
		if count == 0 then
			break
		end
	end
	return best
end

return FilmWay
