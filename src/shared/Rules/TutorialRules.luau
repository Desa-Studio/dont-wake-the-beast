--!strict
-- TutorialRules: the six steps of the first session (decision D90): which fact moves each one, what
-- the player is shown while it is in course and which steps a player who already did them skips.
-- `done` is always how many steps are done, from 0 to STEPS.
local TreadmillConfig = require(script.Parent.Parent.Config.Treadmill)
local Config = require(script.Parent.Parent.Config.Tutorial)
local Beast = require(script.Parent.Parent.Types.Beast)
local Tutorial = require(script.Parent.Parent.Types.Tutorial)
local BeastRegistry = require(script.Parent.BeastRegistry)
local TreadmillRules = require(script.Parent.TreadmillRules)

-- What the player has now, whenever they got it.
export type Facts = {
	read speed: number,
	-- The levels of every upgrade, added up.
	read upgrades: number,
	-- How many beasts of the pen are Rare or better.
	read rares: number,
}

-- One step: the fact that ends it and the goal it shows with empty arms and with a beast in them.
type Step = {
	read fact: Tutorial.Fact,
	read goal: Tutorial.Goal,
	read carrying: Tutorial.Goal,
}

local STEPS: { Step } = {
	{ fact = "captured", goal = "capture", carrying = "capture" },
	{ fact = "delivered", goal = "capture", carrying = "deliver" },
	{ fact = "collected", goal = "collect", carrying = "collect" },
	{ fact = "trained", goal = "train", carrying = "train" },
	{ fact = "rare", goal = "rare", carrying = "bring" },
	{ fact = "upgraded", goal = "upgrade", carrying = "upgrade" },
}
table.freeze(STEPS)

-- The treadmill of a new player: no rebirths and the first step of the shop's ladder.
local FIRST_LEVEL = 0
local FIRST_LADDER = TreadmillConfig.Ladder[1]

local TutorialRules = {}

-- How many steps the tutorial has.
TutorialRules.STEPS = #STEPS

-- The steps done after `fact`: one more when it is the fact of the step in course, the same if not.
function TutorialRules.next(done: number, fact: Tutorial.Fact): number
	local step = STEPS[done + 1]
	return if step and step.fact == fact then done + 1 else done
end

-- The Speed the fourth step asks for: TrainSeconds on the treadmill of a new player.
function TutorialRules.trainSpeed(): number
	return TreadmillRules.gainPerSecond(FIRST_LEVEL, FIRST_LADDER, false, false)
		* Config.TrainSeconds
end

-- Whether the player of `facts` already has what the step that ends with `fact` leaves. The first
-- three leave nothing that lasts: the player always does them.
local function has(facts: Facts, fact: Tutorial.Fact): boolean
	if fact == "trained" then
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

-- What the player is shown with `done` steps done, `carrying` a beast or not; nil once all are.
function TutorialRules.goalOf(done: number, carrying: boolean): Tutorial.Goal?
	local step = STEPS[done + 1]
	if step == nil then
		return nil
	end
	return if carrying then step.carrying else step.goal
end

-- Whether species `id` ends the fifth step: Rare or better. Throws for a species the game lacks.
function TutorialRules.isRare(id: string): boolean
	local rank = table.find(Beast.Rarities, BeastRegistry.get(id).rarity)
	local rare = table.find(Beast.Rarities, "Rare" :: Beast.Rarity)
	return rank ~= nil and rare ~= nil and rank >= rare
end

return TutorialRules
