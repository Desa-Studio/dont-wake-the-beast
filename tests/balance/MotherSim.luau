--!strict
-- MotherSim: the mothers that run after the simulated player (spec 009, L), who always outruns them and never
-- gets a bite, for no time: the most they can give.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trip = require(ReplicatedStorage.Shared.Config.Trip)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local GuardRules = require(ReplicatedStorage.Shared.Rules.GuardRules)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local SimState = require(script.Parent.SimState)

-- A beast as it was taken: where, when and what the player carried then.
export type Taken = {
	read entry: Economy.PenEntry,
	read biome: string,
	read point: WorldLayout.Point,
	read at: number,
	read weight: number,
}

local MotherSim = {}

-- Whether the way home of the state's player with `taken` is easy enough for her.
local function hasRoom(state: SimState.State, taken: Taken): boolean
	local reduction = UpgradeRules.effect("SoftGrip", state.levels.SoftGrip)
	return GuardRules.hasRoom({
		speed = state.speed,
		-- It was just taken, and it is the only one.
		sleep = Trip.SleepMax,
		weight = taken.weight,
		drain = SleepRules.rateFor(BeastRegistry.get(taken.entry.species).sleepDrain, reduction),
		distance = SimState.distance(taken.point, state.plot.delivery.center),
	})
end

-- Wakes the mother of `taken`, if she comes, and pays for getting away from her. Returns whether she came: she
-- runs all the way home, and no other one does meanwhile.
function MotherSim.meet(state: SimState.State, taken: Taken): boolean
	local minds = GuardRules.wakes(BeastRegistry.get(taken.entry.species).rarity)
	if not state.world.mothers or not minds or not SimState.hasLearned(state) then
		return false
	elseif NightRules.isAsleep(state.nightsFrom + taken.at) or not hasRoom(state, taken) then
		return false
	elseif not GuardRules.comes(taken.biome, state.metMother, state.motherRng:NextNumber()) then
		return false
	end
	state.metMother = true
	state.coins += GuardRules.coins(taken.entry)
	SimState.record(state, "mother", taken.entry.species)
	return true
end

return MotherSim
