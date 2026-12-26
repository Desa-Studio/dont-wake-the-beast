--!strict
-- TutorialRules: the seven steps of the first session (decision D90): which fact moves each one, what
-- the player is shown while it is in course and which steps a player who already did them skips.
-- `done` is always how many steps are done, from 0 to STEPS.
local Biomes = require(script.Parent.Parent.Config.Biomes)
local TreadmillConfig = require(script.Parent.Parent.Config.Treadmill)
local Config = require(script.Parent.Parent.Config.Tutorial)
local Beast = require(script.Parent.Parent.Types.Beast)
local Collection = require(script.Parent.Parent.Types.Collection)
local Tutorial = require(script.Parent.Parent.Types.Tutorial)
local BeastRegistry = require(script.Parent.BeastRegistry)
local SpawnRules = require(script.Parent.SpawnRules)
local StandRules = require(script.Parent.StandRules)
local TreadmillRules = require(script.Parent.TreadmillRules)
local WorldLayout = require(script.Parent.WorldLayout)
local ZoneRules = require(script.Parent.ZoneRules)

-- What the player has now, whenever they got it.
export type Facts = {
	read speed: number,
	-- The levels of every upgrade, added up.
	read upgrades: number,
	-- How many beasts of the pen are Uncommon or better, and how many Rare or better.
	read uncommons: number,
	read rares: number,
}

-- What a player who did every step has since then: the beasts in their pen, the goals they collected, their rebirths,
-- what they brought, how many times they lost their golden one and how long it has waited for them in vain.
export type Since = {
	read beasts: number,
	read goalsDone: number,
	read rebirths: number,
	read collection: Collection.Obtained,
	read lost: number,
	read waited: number,
}

type Point = WorldLayout.Point
type Zone = WorldLayout.Zone

-- One step: the fact that ends it, the goal it shows with empty arms and with a beast in them, and
-- the species that may not wake up on its way home, if any (decisions D90 and D109).
type Step = {
	read fact: Tutorial.Fact,
	read goal: Tutorial.Goal,
	read carrying: Tutorial.Goal,
	read protects: string?,
}

local STEPS: { Step } = {
	{ fact = "captured", goal = "capture", carrying = "capture", protects = Config.FirstSpecies },
	{ fact = "delivered", goal = "capture", carrying = "deliver", protects = Config.FirstSpecies },
	{ fact = "collected", goal = "collect", carrying = "collect" },
	{
		fact = "uncommon",
		goal = "uncommon",
		carrying = "deliver",
		protects = Config.SecondSpecies,
	},
	{ fact = "trained", goal = "train", carrying = "deliver" },
	{ fact = "rare", goal = "rare", carrying = "bring", protects = Config.RareSpecies },
	{ fact = "upgraded", goal = "upgrade", carrying = "upgrade" },
}
table.freeze(STEPS)

-- The last step of the first trip: the beast is home.
local FIRST_TRIP = 2
-- The treadmill of a new player: no rebirths and the first step of the shop's ladder.
local FIRST_LEVEL = 0
local FIRST_LADDER = TreadmillConfig.Ladder[1]

-- How far from any other a beast is laid for a player, and between two spots that are tried, in studs.
local LAID_APART = 12
local LAID_STEP = 4
-- The rows that are tried, one after another, LAID_APART from each other: the one asked for, behind it, before it.
local LAID_ROWS = table.freeze({ 0, 1, -1 })

local TutorialRules = {}

-- How many steps the tutorial has.
TutorialRules.STEPS = #STEPS

-- The steps done after `fact`: one more when it is the fact of the step in course, the same if not.
function TutorialRules.next(done: number, fact: Tutorial.Fact): number
	local step = STEPS[done + 1]
	return if step and step.fact == fact then done + 1 else done
end

-- The Speed the fifth step asks for: TrainSeconds on the treadmill of a new player.
function TutorialRules.trainSpeed(): number
	return TreadmillRules.gainPerSecond(FIRST_LEVEL, FIRST_LADDER, false, false)
		* Config.TrainSeconds
end

-- Whether the player of `facts` already has what the step that ends with `fact` leaves. The first
-- three leave nothing that lasts: the player always does them.
local function has(facts: Facts, fact: Tutorial.Fact): boolean
	if fact == "uncommon" then
		return facts.uncommons > 0
	elseif fact == "trained" then
		return facts.speed >= TutorialRules.trainSpeed()
	elseif fact == "rare" then
		return facts.rares > 0
	elseif fact == "upgraded" then
		return facts.upgrades > 0
	end
	return false
end

-- Skips, from the step in course on, the ones whose result the player already has.
function TutorialRules.settle(done: number, facts: Facts): number
	local settled = done
	while settled < #STEPS and has(facts, STEPS[settled + 1].fact) do
		settled += 1
	end
	return settled
end

-- Whether a golden beast waits for who did every step: they brought its species but never a golden one, and nothing
-- says that they went on without it.
function TutorialRules.awaitsGolden(since: Since): boolean
	local forms = since.collection[Config.RareSpecies]
	return forms ~= nil
		and forms.Golden == nil
		and since.goalsDone == 0
		and since.rebirths == 0
		and since.beasts < Config.GoldenBeasts
		and since.lost < Config.GoldenTries
		and since.waited < Config.GoldenSeconds
end

-- What the player is shown with `done` steps done, `carrying` a beast or not; nil once all are.
function TutorialRules.goalOf(done: number, carrying: boolean): Tutorial.Goal?
	local step = STEPS[done + 1]
	if step == nil then
		return nil
	end
	return if carrying then step.carrying else step.goal
end

-- Where `goal` is on plot `index`, the player's own: an upgrade, in the circle that opens its window; nil
-- for a sleeping beast.
function TutorialRules.placeIn(index: number, goal: Tutorial.Goal): Point?
	local plot = WorldLayout.plot(index)
	if goal == "deliver" or goal == "bring" then
		return plot.delivery.center
	elseif goal == "collect" then
		return plot.plate.center
	elseif goal == "train" then
		return plot.treadmill
	elseif goal == "upgrade" then
		local stand = StandRules.spot(index, "Upgrades")
		return if stand then stand.center else nil
	end
	return nil
end

-- Whether the step `step`, from 1, is of the first trip: to the first beast and back home with it.
function TutorialRules.isFirstTrip(step: number): boolean
	return step <= FIRST_TRIP
end

-- Whether nothing the player does or gets sounds when step `step`, from 1, ends: they are fast enough, on the
-- treadmill. The others end with a capture, a delivery, coins or an upgrade.
function TutorialRules.endsUnheard(step: number): boolean
	local ended = STEPS[step]
	return ended ~= nil and ended.fact == "trained"
end

-- Whether a client that was told `shown` already shows `view`.
function TutorialRules.isShown(shown: Tutorial.TutorialView?, view: Tutorial.TutorialView): boolean
	if shown == nil or shown.step ~= view.step or shown.goal ~= view.goal then
		return false
	end
	local from, to = shown.at, view.at
	return if from and to then from.x == to.x and from.z == to.z else from == to
end

-- The species that may not wake up in the arms of a player with `done` steps done; nil for none.
function TutorialRules.protectedSpecies(done: number): string?
	local step = STEPS[done + 1]
	return if step then step.protects else nil
end

-- The sleeping beast of `species` among `beasts` with the shortest way to `home`; nil when none sleeps.
function TutorialRules.nearest(
	beasts: { Beast.Record },
	species: string,
	home: Point
): Beast.Record?
	local found: Beast.Record?, least = nil, math.huge
	for _, beast in beasts do
		local studs = (beast.position.X - home.x) ^ 2 + (beast.position.Z - home.z) ^ 2
		if beast.species == species and beast.state == "Sleeping" and studs < least then
			found, least = beast, studs
		end
	end
	return found
end

-- The spot of the row at `z`, inside `edge` of the middle, nearest to `x` where nothing of `blocked` is and
-- LAID_APART or more from `taken`; nil without room.
local function spotOf(
	x: number,
	z: number,
	edge: number,
	blocked: { Zone },
	taken: { Point }
): Point?
	local found: Point?, least = nil, math.huge
	for across = -edge, edge, LAID_STEP do
		local point: Point = { x = across, z = z }
		local isApart = math.abs(across - x) < least
		for _, other in taken do
			isApart = isApart and (other.x - across) ^ 2 + (other.z - z) ^ 2 >= LAID_APART ^ 2
		end
		if isApart and ZoneRules.isClear(point, blocked) then
			found, least = point, math.abs(across - x)
		end
	end
	return found
end

-- Where a beast for the owner of plot `index` sleeps in the server of `seed`: `along` the strip of the first
-- biome, as a share of it, or in the row next to it, as straight ahead of the plot as it can be clear of what is
-- solid and of `taken`, those that sleep already. nil without room.
function TutorialRules.laidPoint(
	seed: number,
	index: number,
	along: number,
	taken: { Point }
): Point?
	local biome = WorldLayout.biomes()[1]
	local strip, blocked = WorldLayout.biome(biome), SpawnRules.blocked(seed, biome)
	local x, z = WorldLayout.plot(index).origin.x, -(strip.start + along * strip.length)
	local edge = strip.width / 2 - Biomes[biome].EdgeMargin
	for _, row in LAID_ROWS do
		local spot = spotOf(x, z - row * LAID_APART, edge, blocked, taken)
		if spot then
			return spot
		end
	end
	return nil
end

-- Whether species `id` is of `rarity` or better. Throws for a species the game lacks.
local function isAtLeast(id: string, rarity: Beast.Rarity): boolean
	local rank = table.find(Beast.Rarities, BeastRegistry.get(id).rarity)
	local least = table.find(Beast.Rarities, rarity)
	return rank ~= nil and least ~= nil and rank >= least
end

-- Whether species `id` ends the fourth step: Uncommon or better. Throws for a species the game lacks.
function TutorialRules.isUncommon(id: string): boolean
	return isAtLeast(id, "Uncommon")
end

-- Whether species `id` ends the sixth step: Rare or better. Throws for a species the game lacks.
function TutorialRules.isRare(id: string): boolean
	return isAtLeast(id, "Rare")
end

return TutorialRules
