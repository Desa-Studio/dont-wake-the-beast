--!strict
-- Arrivals: how a Crystal comes: a dark ring closes on the feet of the beast, there is nothing for an
-- instant, and then it hits (spec 007, J4). Its pillar waits for the hit. In `Low` there is no ring.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WonderLooks = require(ReplicatedStorage.Shared.Config.WonderLooks)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local Wonder = require(ReplicatedStorage.Shared.Types.Wonder)
local Pillars = require(script.Parent.Pillars)
local Ribbons = require(script.Parent.Ribbons)
local Rings = require(script.Parent.Rings)

-- `since` is how long ago it started; nil in the reserve.
type Arrival = {
	read spot: Part,
	read ring: Rings.Ring,
	kind: string,
	since: number?,
}

local LOOK = WonderLooks.Arrival
local NAME = "Arrival"
-- How high over the ground the ring runs.
local UP = 0.4

local Arrivals = {}

local parent: Instance? = nil
local arrivals: { Arrival } = {}
local detail: Creature.Detail = "High"

local function take(folder: Instance): Arrival
	for _, arrival in arrivals do
		if arrival.since == nil then
			return arrival
		end
	end
	local spot = Ribbons.spot(NAME)
	spot.Parent = folder
	local arrival: Arrival =
		{ spot = spot, ring = Rings.build(spot, LOOK.Color, 0), kind = "", since = nil }
	table.insert(arrivals, arrival)
	return arrival
end

-- Says where the rings go in the world.
function Arrivals.mount(folder: Instance)
	parent = folder
end

-- Plays how the beast `view` comes.
function Arrivals.play(view: Wonder.WonderView)
	local folder = parent
	if folder then
		local arrival = take(folder)
		arrival.kind, arrival.since = view.kind, 0
		arrival.spot.CFrame = CFrame.new(view.x, UP, view.z)
		Pillars.hold(view.id, LOOK.StrikeAt)
	end
end

-- Moves them on by `seconds`. `strike` is told of each one that hits, and where.
function Arrivals.step(seconds: number, strike: (kind: string, at: CFrame) -> ())
	for _, arrival in arrivals do
		local since = arrival.since
		if since == nil then
			continue
		end
		since += seconds
		arrival.since = since
		local done = if detail == "High" then since / LOOK.CloseSeconds else 1
		Rings.close(arrival.ring, done, LOOK.FromStuds, LOOK.ToStuds, LOOK.Width)
		if since >= LOOK.StrikeAt then
			arrival.since = nil
			strike(arrival.kind, arrival.spot.CFrame)
		end
	end
end

-- How much shows from now on.
function Arrivals.setDetail(wanted: Creature.Detail)
	detail = wanted
end

return Arrivals
