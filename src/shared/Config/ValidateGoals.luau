--!strict
-- ValidateGoals: checks the goals after the tutorial before the server starts (spec 006).
-- ValidateProgress.all calls `all`.
local Goals = require(script.Parent.Goals)
local Biome = require(script.Parent.Parent.Types.Biome)

local KINDS = table.freeze({
	"beasts",
	"speed",
	"upgrades",
	"cart",
	"epic",
	"biome",
	"beastOf",
	"rebirths",
})
local PLACES = table.freeze({ "Beast", "Treadmill", "Upgrades", "Rebirth", "Biomes" })
-- The kinds that name a biome.
local OF_BIOME = table.freeze({ "biome", "beastOf" })
-- Reason: compared with a name read from a table; the list holds only string literals.
local BIOME_NAMES = Biome.Names :: { string }

local ValidateGoals = {}

local function isWhole(value: unknown): boolean
	return type(value) == "number" and value > 0 and value < math.huge and value % 1 == 0
end

-- Adds to `problems` what is wrong with `goal`.
-- Reason: the goal arrives unchecked, as a broken Config would hand it.
local function checkGoal(goal: any, problems: { string })
	local label = `goal {tostring(goal.Id)}`
	if not table.find(KINDS, goal.Kind) then
		table.insert(problems, `{label}: Kind is not one the game knows`)
	end
	if not table.find(PLACES, goal.Place) then
		table.insert(problems, `{label}: Place is not one the arrow leads to`)
	end
	if not isWhole(goal.Need) then
		table.insert(problems, `{label}: Need is not a positive whole number`)
	end
	if goal.PassedAt ~= nil and not isWhole(goal.PassedAt) then
		table.insert(problems, `{label}: PassedAt is not a positive whole number`)
	end
	if table.find(OF_BIOME, goal.Kind) and not table.find(BIOME_NAMES, goal.Biome) then
		table.insert(problems, `{label}: Biome is not a biome of the game`)
	end
end

-- Returns one line per problem of `config`, empty when it has none.
function ValidateGoals.all(config: Goals.GoalsConfig): { string }
	local problems: { string } = {}
	local seen: { [string]: boolean } = {}
	for _, goal in config.List do
		if seen[goal.Id] then
			table.insert(problems, `goal {goal.Id} is there twice`)
		end
		seen[goal.Id] = true
		checkGoal(goal, problems)
	end
	if not isWhole(config.RewardSeconds) then
		table.insert(problems, "goals: RewardSeconds is not a positive whole number")
	end
	if not isWhole(config.RewardMin) then
		table.insert(problems, "goals: RewardMin is not a positive whole number")
	end
	return problems
end

return ValidateGoals
