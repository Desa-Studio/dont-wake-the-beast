--!strict
-- EdgePlace: where a pin goes on the edge of the screen for something in the world that the camera may not
-- see, and which way it points. Everything in real px, but for where the thing is from the camera.
local HudPieces = require(script.Parent.HudPieces)

-- How far a place comes in each time that something is under it.
local STEP = 12

-- Where the middle of the pin goes, and which way it points: one long, right and down.
export type Place = { read at: Vector2, read pointing: Vector2 }

local EdgePlace = {}

local DOWN = Vector2.yAxis

local function middleOf(area: Rect): Vector2
	return (area.Min + area.Max) / 2
end

local function isInside(area: Rect, at: Vector2): boolean
	return at.X >= area.Min.X and at.X <= area.Max.X and at.Y >= area.Min.Y and at.Y <= area.Max.Y
end

-- Which way on the screen something is that is at `toward` from the camera. What is behind is never up: who
-- turns round finds it.
local function wayTo(toward: Vector3): Vector2
	local way = Vector2.new(toward.X, -toward.Y)
	if toward.Z > 0 then
		way = Vector2.new(way.X, math.abs(way.Y))
	end
	return if way.Magnitude > 1e-3 then way.Unit else DOWN
end

-- The place in `area` for something at `toward` from the camera, X to its right, Y up and Z behind it, and at
-- `onScreen` of the screen, nil behind the camera: over it, pointing down, or on the edge towards it.
function EdgePlace.of(area: Rect, toward: Vector3, onScreen: Vector2?): Place
	if onScreen and isInside(area, onScreen) then
		return { at = onScreen, pointing = DOWN }
	end
	local middle = middleOf(area)
	-- From the middle of the area to where it is, so that it slides over the edge without a jump.
	local off = if onScreen then onScreen - middle else Vector2.zero
	local way = if off.Magnitude > 1 then off.Unit else wayTo(toward)
	local half = (area.Max - area.Min) / 2
	local across = if way.X == 0 then math.huge else half.X / math.abs(way.X)
	local along = if way.Y == 0 then math.huge else half.Y / math.abs(way.Y)
	return { at = middle + way * math.min(across, along), pointing = way }
end

-- The nearest place to `at`, on its way to the middle of `area`, where a box of `size` covers none of
-- `pieces`; `at` itself when there is none.
function EdgePlace.clear(area: Rect, at: Vector2, size: Vector2, pieces: { Rect }): Vector2
	local way = middleOf(area) - at
	local length = way.Magnitude
	local gone = 0
	while gone <= length do
		local place = if gone == 0 then at else at + way / length * gone
		if not HudPieces.covers(pieces, place, size) then
			return place
		end
		gone += STEP
	end
	return at
end

return EdgePlace
