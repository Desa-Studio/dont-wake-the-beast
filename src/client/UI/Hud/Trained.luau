--!strict
-- Trained: how much Speed the player lacks to be as fast as the tutorial asks, and whether they may get off the
-- treadmill: what TutorialHint says and what makes the Stop button of TreadmillPrompt pulse are one thing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TutorialRules = require(ReplicatedStorage.Shared.Rules.TutorialRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

type ClientContext = ClientContext.ClientContext

local Trained = {}

-- How much Speed the player lacks; 0 or less once they have it.
function Trained.left(ctx: ClientContext): number
	local serverTime = ctx.deps.serverTime
	local speed = ctx.ProgressControls.speedAt(if serverTime then serverTime() else 0)
	return math.ceil(TutorialRules.trainSpeed() - speed)
end

-- Whether a player in the tutorial trains for nothing: they are fast enough, and the server knows.
function Trained.isDone(ctx: ClientContext): boolean
	local step = ctx.TutorialView.view()
	return step ~= nil
		and step.goal ~= "train"
		and ctx.ProgressControls.training() ~= nil
		and Trained.left(ctx) <= 0
end

return Trained
