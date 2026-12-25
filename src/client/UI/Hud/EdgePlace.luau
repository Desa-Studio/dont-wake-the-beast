--!strict
-- EdgePlace: where a pin goes on the edge of the screen for something in the world that the camera may not
-- see, and which way it points. Everything in real px, but for where the thing is from the camera.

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

-- How far a point at `at` goes towards `way` until it leaves the box from `low` to `high`: 0 when it is out.
local function outOf(at: Vector2, way: Vector2, low: Vector2, high: Vector2): number
	if at.X <= low.X or at.X >= high.X or at.Y <= low.Y or at.Y >= high.Y then
		return 0
	end
	local across, along = math.huge, math.huge
	if way.X ~= 0 then
		across = ((if way.X > 0 then high.X else low.X) - at.X) / way.X
	end
	if way.Y ~= 0 then
		along = ((if way.Y > 0 then high.Y else low.Y) - at.Y) / way.Y
	end
	return math.min(across, along)
end

-- The nearest place to `at`, on its way to the middle of `area`, where a box of `size` covers none of
-- `pieces`; `at` itself when there is none. With `tip`, the box is that much longer on that side. It jumps from
-- piece to piece: it is asked in every frame, and most of the time there is none or one.
function EdgePlace.clear(
	area: Rect,
	at: Vector2,
	size: Vector2,
	pieces: { Rect },
	tip: Vector2?
): Vector2
	local more = tip or Vector2.zero
	local half, off = (size + more:Abs()) / 2, more / 2
	local way = middleOf(area) - at
	local length = way.Magnitude
	way = if length > 0 then way / length else Vector2.zero
	local place, gone = at, 0
	repeat
		local further = 0
		for _, piece in pieces do
			-- The piece as big as the middle of the box has to stay out of.
			local out = outOf(place + off, way, piece.Min - half, piece.Max + half)
			further = math.max(further, out)
		end
		if further == 0 then
			return place
		end
		-- A hair more, so that it does not land on the edge it has just left.
		gone += further + 0.5
		place = at + way * gone
	until gone > length
	return at
end

return EdgePlace
