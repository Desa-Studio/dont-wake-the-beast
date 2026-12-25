--!strict
-- SleepHits: what a bump takes from the Sleep bars (spec 009): how much, to say it for a moment in the bar of
-- each beast, and how hard they jolt. It compares each state of the cargo with the one before: what a bar
-- lost at once, and not what the time took from it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local Theme = require(script.Parent.Parent.Theme)

local JOLT = Theme.Guide.Jolt

-- One hit on a bar: the points it took.
export type Hit = { read points: number }

export type Hits = {
	-- Looks at the cargo, which has just changed.
	read look: () -> (),
	-- The last hit on the bar of the beast `id` that is still worth saying, or nil.
	read of: (id: string) -> Hit?,
	-- How far the last one still turns the bars, in degrees, `seconds` after the last look.
	read jolt: (seconds: number) -> number,
}

local SleepHits = {}

-- Follows the cargo of the player as it is now and at each `look`, before the bars are drawn.
function SleepHits.new(ctx: ClientContext.ClientContext): Hits
	local clock = ctx.deps.clock or os.clock
	local before: { [string]: TripTypes.TripBeast } = {}
	local hits: { [string]: { hit: Hit, endsAt: number } } = {}
	local most, left = 0, 0
	local function look()
		local now: { [string]: TripTypes.TripBeast } = {}
		local worst = 0
		for _, beast in ctx.TripControls.cargo() do
			now[beast.id] = beast
			local last = before[beast.id]
			local points = if last then math.round(SleepRules.lost(last, beast)) else 0
			if points > 0 then
				hits[beast.id] = { hit = { points = points }, endsAt = clock() + JOLT.Says }
				worst = math.max(worst, points)
			end
		end
		before = now
		for id in hits do
			if now[id] == nil then
				hits[id] = nil
			end
		end
		if worst > 0 and not CameraShot.isStill() then
			most, left = math.min(JOLT.Turn * worst, JOLT.Most), JOLT.Seconds
		end
	end
	look()
	return table.freeze({
		look = look,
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
