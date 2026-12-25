--!strict
-- GiantRules: when a sleeping giant of the map begins to wake up, which one, where the players calm it,
-- how much calm it takes and what that pays (spec 007, G1). The clock of the servers alone says when, on
-- the nights of NightRules, so that every server wakes its own at the same second.
local Giant = require(script.Parent.Parent.Config.Giant)
local Landmarks = require(script.Parent.Parent.Config.Landmarks)
local MapPieces = require(script.Parent.Parent.Config.MapPieces)
local Night = require(script.Parent.Parent.Config.Night)
local World = require(script.Parent.Parent.Config.World)
local GiantTypes = require(script.Parent.Parent.Types.Giant)
local LandmarkRules = require(script.Parent.LandmarkRules)
local NightRules = require(script.Parent.NightRules)
local WorldLayout = require(script.Parent.WorldLayout)

type Zone = WorldLayout.Zone

-- Stirring: it is about to wake up. Waking: the players calm it. Ending: it sleeps again or it sneezed.
export type Phase = "Asleep" | "Stirring" | "Waking" | "Ending"

export type Moment = {
	-- The number of the time it is, or of the next one.
	read turn: number,
	read phase: Phase,
	-- When it begins to stir and to wake up, when nobody calms it any more and when all is over.
	read stirsAt: number,
	read wakesAt: number,
	read endsAt: number,
	read overAt: number,
}

-- What the choice of a giant needs to know of a player: the biomes they have open and how fast they walk.
export type Walker = { read biomes: { string }, read walkSpeed: number }

local EVERY = Giant.EveryNights * Night.EverySeconds

local GiantRules = {}

-- The seconds from one to the next.
GiantRules.every = EVERY

-- Returns the moments of one that begins to stir at `stirsAt`.
function GiantRules.spanFrom(stirsAt: number): (number, number, number)
	local wakesAt = stirsAt + Giant.StirSeconds
	local endsAt = wakesAt + Giant.WakeSeconds
	return wakesAt, endsAt, endsAt + Giant.EndSeconds
end

-- When the giant of `turn` begins to stir.
local function stirsAt(turn: number): number
	local _, dawn = NightRules.spanOf(turn * Giant.EveryNights)
	return dawn + Giant.AfterDawnSeconds
end

-- Returns the moment of the giants at `now`, in seconds of the clock of the servers.
function GiantRules.at(now: number): Moment
	local turn = math.floor(now / EVERY)
	local startsAt = stirsAt(turn)
	local wakesAt, endsAt, overAt = GiantRules.spanFrom(startsAt)
	if now >= overAt then
		turn += 1
		startsAt = stirsAt(turn)
		wakesAt, endsAt, overAt = GiantRules.spanFrom(startsAt)
	end
	local phase: Phase = if now < startsAt
		then "Asleep"
		elseif now < wakesAt then "Stirring"
		elseif now < endsAt then "Waking"
		else "Ending"
	return table.freeze({
		turn = turn,
		phase = phase,
		stirsAt = startsAt,
		wakesAt = wakesAt,
		endsAt = endsAt,
		overAt = overAt,
	})
end

-- The ground under the head of each giant.
local heads: { [string]: Zone } = {}
for name, place in Giant.Places do
	for _, landmark in Landmarks do
		if landmark.Piece == place.Piece then
			local piece, frame = MapPieces[place.Piece], LandmarkRules.frameOf(landmark)
			local middle, size = frame * piece.Offset, frame:VectorToWorldSpace(piece.Size):Abs()
			heads[name] =
				{ center = { x = middle.X, z = middle.Z }, size = { x = size.X, z = size.Z } }
		end
	end
end
table.freeze(heads)

-- How far `position` is from the giant `name`, over the ground.
local function distanceTo(name: string, position: Vector3): number
	local head = heads[name]
	local x = math.max(0, math.abs(position.X - head.center.x) - head.size.x / 2)
	local z = math.max(0, math.abs(position.Z - head.center.z) - head.size.z / 2)
	return math.sqrt(x * x + z * z)
end

-- Whether a player at `position` calms the giant `name`: on one of its lights, or by its head.
function GiantRules.canCalm(name: string, position: Vector3): boolean
	-- Written so that a place that is not a number, which compares false with everything, is refused.
	if not (position.Magnitude < math.huge) then
		return false
	end
	if distanceTo(name, position) <= Giant.HeadReach then
		return true
	end
	local here = Vector2.new(position.X, position.Z)
	for _, spot in Giant.Places[name].Spots do
		if (spot - here).Magnitude <= Giant.SpotRadius then
			return true
		end
	end
	return false
end

-- Returns the light of the giant `name` that is nearest to `position`.
function GiantRules.nearestSpot(name: string, position: Vector3): Vector2
	local here = Vector2.new(position.X, position.Z)
	local nearest, best = Vector2.zero, math.huge
	for _, spot in Giant.Places[name].Spots do
		local distance = (spot - here).Magnitude
		if distance < best then
			nearest, best = spot, distance
		end
	end
	return nearest
end

-- How far the lights of `place` are from the edge of the plaza.
local function walkTo(place: Giant.Place): number
	return math.max(0, -place.Spots[1].Y - World.PlazaDepth)
end

-- Whether everybody of `walkers` can get to `place` in time.
local function isOpenTo(place: Giant.Place, walkers: { Walker }): boolean
	if place.Biome == nil then
		return true
	end
	for _, walker in walkers do
		local isOpen = table.find(walker.biomes, place.Biome) ~= nil
		if not isOpen or walkTo(place) > walker.walkSpeed * Giant.TravelSeconds then
			return false
		end
	end
	return true
end

-- Whether `walker` may go to the giant `name` and gets there from the plaza in TravelSeconds.
function GiantRules.isInTime(name: string, walker: Walker): boolean
	return isOpenTo(Giant.Places[name], { walker })
end

-- Returns the giant that wakes up in `turn` on a server with `walkers`: those that all of them get to take
-- turns. The first two are always among them.
function GiantRules.pick(turn: number, walkers: { Walker }): string
	local able: { string } = {}
	for _, name in Giant.Order do
		if isOpenTo(Giant.Places[name], walkers) then
			table.insert(able, name)
		end
	end
	return able[turn % #able + 1]
end

-- Returns the seconds of calm that put it back to sleep with `players` on the server.
function GiantRules.goalFor(players: number): number
	return Giant.GoalSeconds + Giant.GoalPerPlayer * math.max(0, players - 1)
end

-- Returns the calm that `bar` has at `now`, of the `goal` it needs.
function GiantRules.calmAt(bar: GiantTypes.Bar, goal: number, now: number): number
	return math.clamp(bar.value + bar.rate * math.max(0, now - bar.at), 0, goal)
end

-- Returns the seconds that a player at `position` who walks at `walkSpeed` takes to begin to calm the giant `name`.
function GiantRules.secondsTo(name: string, position: Vector3, walkSpeed: number): number
	if GiantRules.canCalm(name, position) then
		return 0
	end
	local spot = GiantRules.nearestSpot(name, position)
	local studs = (spot - Vector2.new(position.X, position.Z)).Magnitude
	return studs * Giant.WayTimes / walkSpeed + Giant.SettleSeconds
end

-- Whether a player who gets to the giant of `view` `seconds` after `now` does something there: before it
-- sneezes there is time to calm it, if the others of the server come too, and they help enough to be paid.
function GiantRules.isWorthGoing(view: GiantTypes.GiantView, now: number, seconds: number): boolean
	local from = math.max(now + seconds, view.wakesAt)
	local left = view.goal - GiantRules.calmAt(view.bar, view.goal, from)
	local players = 1 + (view.goal - Giant.GoalSeconds) / Giant.GoalPerPlayer
	local isPaid = GiantRules.isPaid(left / (view.bar.rate + 1))
	return isPaid and from + left / math.max(view.bar.rate + 1, players) <= view.endsAt
end

-- Returns what the giant of `view` does at `now`.
function GiantRules.stageOf(view: GiantTypes.GiantView, now: number): GiantTypes.Stage
	if view.ending then
		return "Ending"
	end
	return if now < view.wakesAt then "Stirring" else "Waking"
end

-- Returns how open the eye of the giant of `view` is at `now`, from 0 to 1: it opens all along its time,
-- and the calm it has closes it.
function GiantRules.eyeOpen(view: GiantTypes.GiantView, now: number): number
	local endedAt = view.endedAt or math.huge
	local at = math.min(now, endedAt, view.endsAt)
	local woken = math.clamp((at - view.wakesAt) / (view.endsAt - view.wakesAt), 0, 1)
	local calm = GiantRules.calmAt(view.bar, view.goal, at) / view.goal
	local open = math.sqrt(woken) * (1 - calm)
	if view.ending == nil then
		return open
	end
	-- Asleep again, it shuts; the sneeze shuts it too, at once.
	local shutting = if view.ending == "Calmed" then Giant.ShutSeconds else Giant.SneezeSeconds
	return open * math.clamp(1 - (now - endedAt) / shutting, 0, 1)
end

-- Whether a player who helped for `seconds` is paid.
function GiantRules.isPaid(seconds: number): boolean
	return seconds >= Giant.HelpSeconds
end

-- The coins it pays a player whose pen makes `rate` coins per second.
function GiantRules.reward(rate: number): number
	return math.max(math.floor(rate * Giant.RewardSeconds), Giant.RewardMin)
end

return GiantRules
