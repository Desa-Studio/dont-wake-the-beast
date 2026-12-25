--!strict
-- DreamSim: the Dream Bed of the simulated player (spec 010, P), who never leaves it empty: each time they get home
-- the one whose dream is over is up, and the beast of the pen that gains the most coins goes in. They play
-- DAY_SECONDS a day, and every dream is over by the next day.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DreamRules = require(ReplicatedStorage.Shared.Rules.DreamRules)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local SimState = require(script.Parent.SimState)

type State = SimState.State

-- How long the player plays each day.
local DAY_SECONDS = 2700

local DreamSim = {}

-- The place of the beast that gains the most by growing, or nil when none would.
local function bestOf(state: State): number?
	local best: number?, most = nil, 0
	for index, entry in state.pen do
		if DreamRules.canGrow(entry) then
			local gain = EconomyRules.beastRate(DreamRules.grown(entry))
				- EconomyRules.beastRate(entry)
			if gain > most then
				best, most = index, gain
			end
		end
	end
	return best
end

-- Sees to the bed of `state`, if its world has one. The caller settles the pen after it.
function DreamSim.visit(state: State)
	if not state.world.dreams then
		return
	end
	local sleeper = DreamRules.sleeper(state.pen)
	if sleeper then
		-- Reason: `sleeper` finds an entry with its hour.
		if DreamRules.left(state.pen[sleeper].wakesAt :: number, state.now) > 0 then
			return
		end
		state.pen[sleeper] = DreamRules.grown(state.pen[sleeper])
		state.dreamsDone += 1
	end
	local index = bestOf(state)
	if index then
		local tomorrow = (state.now // DAY_SECONDS + 1) * DAY_SECONDS
		local wakesAt = math.min(state.now + DreamRules.seconds(state.dreamsDone), tomorrow)
		state.pen[index] = DreamRules.asleep(state.pen[index], wakesAt)
	end
end

return DreamSim
