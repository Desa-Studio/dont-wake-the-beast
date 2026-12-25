--!strict
-- Prize: the coins that the pen made while the player was away and that wait on it (spec 012, AX): what they came
-- back for goes before any goal. It is over once they are collected, or taken by a rebirth; what the pen makes from
-- then on is no prize. GoalControls asks each time the coins on the pen change, so that none of those moments is
-- missed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Economy)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

type ClientContext = ClientContext.ClientContext

-- With less than this share of them on the pen, they were collected: until then the pen has them all, and after it
-- starts again from less than a coin.
local LEAST = 0.25

local Prize = {}

local isTaken = false

-- How many coins wait on the pen, those of the absence and the rest; nil when there is no prize.
function Prize.of(ctx: ClientContext): number?
	local economy, serverTime = ctx.EconomyControls, ctx.deps.serverTime
	local absence, pile = economy.absence(), economy.uncollected()
	if isTaken or absence == nil or pile == nil or serverTime == nil then
		return nil
	elseif absence.seconds < Config.WelcomeSeconds or absence.coins < 1 then
		return nil
	end
	local coins = EconomyRules.accrued(pile, serverTime())
	if coins < absence.coins * LEAST then
		isTaken = true
		return nil
	end
	return math.floor(coins)
end

return Prize
