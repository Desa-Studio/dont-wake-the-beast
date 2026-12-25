--!strict
-- Reach: takes out of the world the pieces of the map that the player cannot make out (Rules/ReachRules)
-- and puts them back as they come near: a few each frame, so that nothing stutters at a gate. What it
-- takes out is kept, not destroyed. Without a position it leaves everything in the world.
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

local Reach = {}

local entries: { Entry } = {}
local cursor = 0
local isLow = false

-- Follows from now on `model`, `size` studs from corner to corner with its middle `at`, that stands in
-- `home` already. One that nobody at `place` could make out leaves the world at once: when the game
-- starts, the whole map is made and little of it shows.
function Reach.keep(model: Model, home: Instance, at: Vector3, size: number, place: Vector3?)
	local middle: WorldLayout.Point = { x = at.X, z = at.Z }
	local shown = place == nil
		or ReachRules.isSeen({ x = place.X, z = place.Z }, middle, size, false, isLow)
	if not shown then
		model.Parent = nil
	end
	table.insert(entries, { model = model, home = home, at = middle, size = size, shown = shown })
end

function Reach.setLow(low: boolean)
	isLow = low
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
	for _ = 1, math.min(LOOKS, #entries) do
		cursor = cursor % #entries + 1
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
		local seen = ReachRules.isSeen(from, entry.at, entry.size, entry.shown, isLow)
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
end

return Reach
