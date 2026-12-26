--!strict
-- FarSnore: the snore bubble of a creature that sleeps too far to be animated, where its one still mesh
-- would not say that it sleeps. It is the bubble its drawing has already, over its back, as its body hides its
-- snout from whoever comes from behind. It grows in a few sizes as it floats up, so each one is written a few
-- times in a breath and not in every frame: `due` says when. CreatureDrawings looks at its far drawings and
-- moves what this sends.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local CreatureLevels = require(script.Parent.CreatureLevels)
local CreaturePose = require(script.Parent.CreaturePose)

-- What a drawing says of its snore from afar.
export type Snorer = {
	creature: Creature.Creature,
	bubble: CreatureLevels.Bubble,
	clip: string,
	distance: number,
	scale: number,
	-- How far into its breath it was when the clock of the drawings started, so that they do not all go at once,
	-- and when it has to be written next, on that clock.
	phase: number,
	due: number,
}

local FAR = CreatureView.FarBubble
local STEP = FAR.Grows / FAR.Steps
-- How long one that has no bubble waits to be looked at again.
local REST = 0.5
-- The breaths of a row of drawings: each is this share of one ahead of the last, which spreads any
-- number of them.
local SPREAD = 0.618

local FarSnore = {}

-- How far into its breath the drawing that came after `count` others starts: the first, at its beginning.
function FarSnore.phaseOf(count: number): number
	return count * SPREAD % 1 * FAR.Seconds
end

-- Whether the clip of `snorer` has a bubble: not while it stirs, nor awake.
local function snores(snorer: Snorer, lying: Creature.Asleep?): boolean
	local breath = if lying then lying.Breaths[snorer.clip] else nil
	return breath ~= nil and breath.Bubble > 0 and snorer.distance <= FAR.Studs
end

-- Gives the bubble of `snorer`, whose creature's origin is at `origin`, what it shows at `now`, and says when
-- the next change is. Only for one that is due, and too far to be animated.
function FarSnore.blow(
	snorer: Snorer,
	origin: CFrame,
	now: number,
	send: (part: BasePart, place: CFrame) -> ()
)
	local lying = CreaturePose.lying(snorer.creature, snorer.clip)
	if lying == nil or not snores(snorer, lying) then
		CreatureLevels.burst(snorer.bubble)
		snorer.due = now + REST
		return
	end
	local seconds = (now + snorer.phase) % FAR.Seconds
	if seconds >= FAR.Grows then
		CreatureLevels.burst(snorer.bubble)
		snorer.due = now + FAR.Seconds - seconds
		return
	end
	local step = math.floor(seconds / STEP) + 1
	local share, scale = step / FAR.Steps, snorer.scale
	local radius = math.min(snorer.distance * FAR.Share * scale, FAR.Most) * share
	-- Over the mesh that shows, which may be taller than the body it sleeps in.
	local creature = snorer.creature
	local over = creature.FarSleepSize.Y / 2 + FAR.Rise * share
	local back = creature.FarSleepOffset + Vector3.new(0, over, 0)
	CreatureLevels.blow(snorer.bubble, radius, origin * (back * scale), send, FAR)
	snorer.due = now + step * STEP - seconds
end

return FarSnore
