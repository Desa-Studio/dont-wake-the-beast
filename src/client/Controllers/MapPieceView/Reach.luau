--!strict
-- Reach: takes out of the world the pieces of the map that the player cannot make out (Rules/ReachRules)
-- and puts them back as they come near: a few each frame, so that nothing stutters at a gate. What it
-- takes out is kept, not destroyed. Without a position it leaves everything in the world. A film far from
-- the player has it show, besides, what can be made out from there (Reach.visit).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ReachRules = require(ReplicatedStorage.Shared.Rules.ReachRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)

type Entry = {
	read model: Model,
	-- Where it goes, and is destroyed with.
	read home: Instance,
	read at: WorldLayout.Point,
	read size: number,
	shown: boolean,
}

-- How many pieces it looks at each frame, and how many of them it may put in or take out.
local LOOKS, MOVES = 60, 12
-- How many it looks at each frame while the ground of a film is not all there: the film waits for it.
local VISIT_LOOKS = 300

local Reach = {}

local entries: { Entry } = {}
local cursor = 0
local isLow = false
-- Where a film is, and how many pieces are still to be looked at since it was told.
local visited: WorldLayout.Point? = nil
local unseen = 0

-- Whether a piece `size` studs big with its middle `at`, in the world already or not (`shown`), can be made
-- out from the player at `from` or from the film.
local function isSeen(
	from: WorldLayout.Point,
	at: WorldLayout.Point,
	size: number,
	shown: boolean
): boolean
	return ReachRules.isSeen(from, at, size, shown, isLow)
		or (visited ~= nil and ReachRules.isSeen(visited, at, size, shown, isLow))
end

-- Follows from now on `model`, `size` studs from corner to corner with its middle `at`, that stands in
-- `home` already. One that nobody at `place` could make out leaves the world at once: when the game
-- starts, the whole map is made and little of it shows.
function Reach.keep(model: Model, home: Instance, at: Vector3, size: number, place: Vector3?)
	local middle: WorldLayout.Point = { x = at.X, z = at.Z }
	local shown = place == nil or isSeen({ x = place.X, z = place.Z }, middle, size, false)
	if not shown then
		model.Parent = nil
	end
	table.insert(entries, { model = model, home = home, at = middle, size = size, shown = shown })
end

function Reach.setLow(low: boolean)
	isLow = low
end

-- Shows from now on what can be made out from `place` too, or no longer without one.
function Reach.visit(place: Vector3?)
	visited = if place then { x = place.X, z = place.Z } else nil
	unseen = if place then #entries else 0
end

-- Whether all that can be made out from the visited place is in the world.
function Reach.isDressed(): boolean
	return unseen <= 0
end

-- The parts that show of the pieces in the world, by their size, within `studs` of `place`.
function Reach.around(place: Vector3, studs: number): { BasePart }
	local found: { BasePart } = {}
	for _, entry in entries do
		local x, z = entry.at.x - place.X, entry.at.z - place.Z
		local reach = studs + entry.size / 2
		if entry.shown and x * x + z * z <= reach * reach then
			for _, part in entry.model:GetChildren() do
				-- Not what only keeps the camera of the player away (LandmarkView), nor what is hidden under
				-- a beast (BiomeView/Clearing).
				if
					part:IsA("BasePart")
					and not part.CanCollide
					and part.LocalTransparencyModifier < 1
				then
					table.insert(found, part)
				end
			end
		end
	end
	return found
end

-- Takes the entry at `index` out of the list: the last one takes its place.
local function forget(index: number)
	entries[index] = entries[#entries]
	entries[#entries] = nil
end

-- Looks at the next pieces from `place`, where the player is.
function Reach.step(place: Vector3)
	local from = { x = place.X, z = place.Z }
	local moves = 0
	for _ = 1, math.min(if unseen > 0 then VISIT_LOOKS else LOOKS, #entries) do
		cursor = cursor % #entries + 1
		unseen -= 1
		local entry = entries[cursor]
		if not entry.home:IsDescendantOf(game) then
			-- The view it was in is gone; what was out of the world would stay for ever.
			entry.model:Destroy()
			forget(cursor)
			cursor -= 1
			if #entries == 0 then
				return
			end
			continue
		end
		local seen = isSeen(from, entry.at, entry.size, entry.shown)
		if seen ~= entry.shown then
			entry.shown = seen
			entry.model.Parent = if seen then entry.home else nil
			moves += 1
			if moves >= MOVES then
				return
			end
		end
	end
end

-- Forgets every piece.
function Reach.clear()
	table.clear(entries)
	cursor = 0
	Reach.visit(nil)
end

return Reach
