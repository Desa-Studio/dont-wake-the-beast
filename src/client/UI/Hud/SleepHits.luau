--!strict
-- SleepHits: what a bump takes from the Sleep bars (spec 009): how much, to say it for a moment in the bar of
-- each beast, and how hard they jolt. It compares each state of the cargo with the one before: what a bar
-- lost at once, and not what the time took from it. Only with the notice of a bump, before it or after: a Calm
-- that did not complete also takes at once the seconds it held.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local Theme = require(script.Parent.Parent.Theme)

local JOLT = Theme.Guide.Jolt

-- The beasts the player carries, by their id.
type Cargo = { [string]: TripTypes.TripBeast }

-- One hit on a bar: the points it took.
export type Hit = { read points: number }

export type Hits = {
	-- Looks at the cargo, which has just changed.
	read look: () -> (),
	-- The server says that the player hit something.
	read bump: () -> (),
	-- The last hit on the bar of the beast `id` that is still worth saying, or nil.
	read of: (id: string) -> Hit?,
	-- How far the last one still turns the bars, in degrees, `seconds` after the last look.
	read jolt: (seconds: number) -> number,
}

local SleepHits = {}

-- What each bar of `now` lost at once since `before`, in whole points, by the id of its beast; nil for none.
local function lossesOf(before: Cargo, now: Cargo): { [string]: number }?
	local losses: { [string]: number } = {}
	for id, beast in now do
		local last = before[id]
		local points = if last then math.round(SleepRules.lost(last, beast)) else 0
		if points > 0 then
			losses[id] = points
		end
	end
	return if next(losses) then losses else nil
end

-- The cargo of the player now, by id.
local function cargoOf(ctx: ClientContext.ClientContext): Cargo
	local cargo: Cargo = {}
	for _, beast in ctx.TripControls.cargo() do
		cargo[beast.id] = beast
	end
	return cargo
end

-- Follows the cargo of the player as it is now, at each `look`, and their bumps.
function SleepHits.new(ctx: ClientContext.ClientContext): Hits
	local clock = ctx.deps.clock or os.clock
	local before = cargoOf(ctx)
	local hits: { [string]: { hit: Hit, endsAt: number } } = {}
	local lost: { points: { [string]: number }, at: number }? = nil
	local bumpedAt = -math.huge
	local most, left = 0, 0
	-- Makes hits of the last losses once their bump is known too.
	local function settle()
		if lost == nil or math.abs(lost.at - bumpedAt) > JOLT.Together then
			return
		end
		local worst = 0
		-- A bump hits every bar: those of the last one go.
		hits = {}
		for id, points in lost.points do
			hits[id] = { hit = { points = points }, endsAt = clock() + JOLT.Says }
			worst = math.max(worst, points)
		end
		lost, bumpedAt = nil, -math.huge
		if not CameraShot.isStill() then
			most, left = math.min(JOLT.Turn * worst, JOLT.Most), JOLT.Seconds
		end
	end
	local function look()
		local now = cargoOf(ctx)
		local points = lossesOf(before, now)
		before = now
		if points then
			lost = { points = points, at = clock() }
			settle()
		end
	end
	return table.freeze({
		look = look,
		bump = function()
			bumpedAt = clock()
			settle()
		end,
		of = function(id: string): Hit?
			local last = hits[id]
			return if last and clock() < last.endsAt then last.hit else nil
		end,
		jolt = function(seconds: number): number
			left = math.max(0, left - seconds)
			return most * left / JOLT.Seconds
		end,
	})
end

return SleepHits
