--!strict
-- ValidateGoals: checks the goals after the tutorial before the server starts (specs 006 and 009).
-- ValidateProgress.all calls `all`.
local Giant = require(script.Parent.Giant)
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
	"mutant",
	"legendary",
	"species",
	"fullPen",
	"giant",
	"drink",
	"help",
	"nap",
	"errand",
})
local PLACES =
	table.freeze({ "Beast", "Treadmill", "Upgrades", "Rebirth", "Biomes", "Giant", "Pen" })
local TASKS = table.freeze({ "bring", "train", "visit", "upgrade" })
-- The kinds that name a biome.
local OF_BIOME = table.freeze({ "biome", "beastOf" })
-- Reason: compared with a name read from a table; the list holds only string literals.
local BIOME_NAMES = Biome.Names :: { string }

-- The fields of the goals that are a positive whole number.
local WHOLE = table.freeze({
	"ErrandsFrom",
	"RewardSeconds",
	"RewardMin",
	"ErrandSeconds",
	"NapSeconds",
	"NapTrySeconds",
	"AnotherSeconds",
	"NearMost",
})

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
	for _, name in { "From", "After", "Seconds" } do
		if goal[name] ~= nil and not isWhole(goal[name]) then
			table.insert(problems, `{label}: {name} is not a positive whole number`)
		end
	end
	if goal.Lay ~= nil and not (goal.Lay.Along > 0 and goal.Lay.Along < 1) then
		table.insert(problems, `{label}: Lay is not in the first biome`)
	end
	if goal.AskFrom ~= nil and not (type(goal.AskFrom) == "number" and goal.AskFrom <= 1) then
		table.insert(problems, `{label}: AskFrom is not a share`)
	end
	local isOfBiome = goal.Biome ~= nil or table.find(OF_BIOME, goal.Kind) ~= nil
	if isOfBiome and not table.find(BIOME_NAMES, goal.Biome) then
		table.insert(problems, `{label}: Biome is not a biome of the game`)
	end
end

-- Adds to `problems` what is wrong with the goals of a first time of `config`, whose goals have the Ids of
-- `ids`.
local function checkFirstTimes(
	config: Goals.GoalsConfig,
	ids: { [string]: boolean },
	problems: { string }
)
	-- Reason: read by the names of its own fields.
	for _, deed in (config.Deeds :: any) :: { [string]: string } do
		for id in ids do
			if string.sub(id, 1, #deed) == deed then
				table.insert(problems, `goal {id} starts like the mark of a deed`)
			end
		end
	end
	-- With more, drinking would make coins; with less, the first one would take all the player has.
	if config.DrinkShare > 1 or config.DrinkFrom < 1 then
		table.insert(problems, "goals: DrinkShare is over 1 or DrinkFrom under it")
	end
	if config.BiomeFirst <= 0 or config.BiomeFirst > 1 then
		table.insert(problems, "goals: BiomeFirst is not a share")
	end
end

-- Returns one line per problem of `config`, empty when it has none.
function ValidateGoals.all(config: Goals.GoalsConfig): { string }
	local problems: { string } = {}
	local seen: { [string]: boolean } = {}
	for _, goals in { config.List, config.Big, config.Errands } do
		for _, goal in goals do
			if seen[goal.Id] then
				table.insert(problems, `goal {goal.Id} is there twice`)
			end
			seen[goal.Id] = true
			checkGoal(goal, problems)
		end
	end
	for _, errand in config.Errands do
		if errand.Kind ~= "errand" then
			table.insert(problems, `goal {errand.Id}: it comes round and its Kind is not errand`)
		end
		if not table.find(TASKS, tostring(errand.Task)) then
			table.insert(problems, `goal {errand.Id}: Task is not one the game knows`)
		end
	end
	for _, name in config.Visits do
		if Giant.Places[name] == nil then
			table.insert(problems, `goals: Visits has "{name}", which is no giant`)
		end
	end
	if #config.Visits == 0 or Giant.Places[config.Visits[1]].Biome ~= nil then
		table.insert(problems, "goals: the first of Visits is not where everybody gets")
	end
	checkFirstTimes(config, seen, problems)
	-- With one alone, a second press that arrives late would be for the next one.
	if #config.Errands < 2 then
		table.insert(problems, "goals: there are not two errands to take turns")
	end
	for _, name in WHOLE do
		-- Reason: read by the names of its own fields.
		if not isWhole((config :: any)[name]) then
			table.insert(problems, `goals: {name} is not a positive whole number`)
		end
	end
	return problems
end

return ValidateGoals
