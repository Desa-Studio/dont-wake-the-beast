--!strict
-- Attacks on the coins of the goals after the tutorial.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Scene = require(ReplicatedStorage.Tests.security.Scene)
local AttackTypes = require(ReplicatedStorage.Tests.security.Attacks.AttackTypes)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

-- A request that needs nothing before it.
local function with(args: Scene.Args): (scene: Scene.Scene) -> Scene.Args
	return function(): Scene.Args
		return args
	end
end

local GOAL = "ClaimGoal"
local goals: { AttackTypes.Attack } = {
	{
		name = "the coins of a goal that is not met",
		action = GOAL,
		code = "incomplete",
		saved = { beasts = PenSteps.beasts(3, "meadow_common") },
		arrange = with({ goal = 1 }),
	},
	{
		name = "the coins of a goal further on, which is met",
		action = GOAL,
		code = "wrong_goal",
		saved = { speed = 5000 },
		arrange = with({ goal = 2 }),
	},
	{
		name = "the coins of a goal twice",
		action = GOAL,
		code = "wrong_goal",
		saved = { beasts = PenSteps.beasts(4, "meadow_common"), goalsDone = 1 },
		arrange = with({ goal = 1 }),
	},
	{
		name = "the coins of an errand that is not done",
		action = GOAL,
		code = "incomplete",
		saved = { goalsDone = 13 },
		arrange = with({ goal = 35 }),
	},
	{
		name = "the coins of an errand whose turn it is not",
		action = GOAL,
		code = "wrong_goal",
		saved = {
			goalsDone = 13,
			goalTally = { big = {}, giant = false, errands = 0, count = 5 },
		},
		arrange = with({ goal = 36 }),
	},
	{
		name = "the coins of a big goal twice",
		action = GOAL,
		code = "wrong_goal",
		saved = {
			goalsDone = 13,
			rebirths = 3,
			goalTally = { big = { rebirth3 = true }, giant = false, errands = 0, count = 0 },
		},
		arrange = with({ goal = 16 }),
	},
	{
		name = "the coins of a goal in the middle of the tutorial",
		action = GOAL,
		code = "wrong_goal",
		saved = { beasts = PenSteps.beasts(4, "meadow_common"), tutorialStep = 2 },
		arrange = with({ goal = 1 }),
	},
}

return { goals }
