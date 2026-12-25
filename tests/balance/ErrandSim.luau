--!strict
-- ErrandSim: the errands of the simulated player (spec 009). Each is done a while after the one before it,
-- for nothing: it neither trains nor walks for them, so here they give more than they can.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local ErrandRules = require(ReplicatedStorage.Shared.Rules.ErrandRules)
local Goal = require(ReplicatedStorage.Shared.Types.Goal)
local SimState = require(script.Parent.SimState)

-- What each errand takes a quick player: two or three trips with a cart, or less.
local SECONDS: { [Goal.Task]: number } = { bring = 180, train = 60, visit = 60, upgrade = 30 }

local ErrandSim = {}

-- Has the errand in course done when its time is up.
function ErrandSim.step(state: SimState.State)
	if state.goalsDone < Goals.ErrandsFrom then
		state.errandAt = state.now
		return
	end
	local errand = ErrandRules.at(state.tally.errands)
	local task: Goal.Task = errand.Task or "bring"
	if state.now - state.errandAt >= SECONDS[task] then
		state.tally.count = errand.Need
	end
end

return ErrandSim
