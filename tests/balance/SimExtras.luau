--!strict
-- SimExtras: what the simulated player of tests/balance gets from what nobody has to do (spec 009): popping
-- the bubbles of the treadmill and helping others, always the most they can give.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Help = require(ReplicatedStorage.Shared.Config.Help)
local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local BubbleRules = require(ReplicatedStorage.Shared.Rules.BubbleRules)
local HelpRules = require(ReplicatedStorage.Shared.Rules.HelpRules)
local TreadmillRules = require(ReplicatedStorage.Shared.Rules.TreadmillRules)
local SimState = require(script.Parent.SimState)

-- The simulated player buys nothing: no ladder step, no VIP and no Energy Drink.
local LADDER = 1
local VIP = false
local DRINK = false

local SimExtras = {}

-- The Speed per second the state's player trains after `rebirths` rebirths: with every bubble popped, in a
-- world where they are.
function SimExtras.trainRate(state: SimState.State, rebirths: number): number
	local rate = TreadmillRules.gainPerSecond(rebirths, LADDER, VIP, DRINK)
	if not state.world.bubbles then
		return rate
	end
	local training = { speed = state.speed, at = state.now, rate = rate, boostedUntil = 0 }
	return rate + BubbleRules.gain(training, state.now) / Treadmill.Bubbles.Every
end

-- The whole ticks the state's player trains after `rebirths` rebirths to have `goal` of Speed: twice as fast
-- while an Energy Drink runs, which starts to count now.
function SimExtras.secondsTo(state: SimState.State, rebirths: number, goal: number): number
	local need, rate = goal - state.speed, SimExtras.trainRate(state, rebirths)
	local boosted = math.max(0, state.drinkUntil - state.now)
	local most = Treadmill.DrinkFactor * rate * boosted
	local seconds = if need <= most
		then need / (Treadmill.DrinkFactor * rate)
		else boosted + (need - most) / rate
	return math.ceil(seconds / Treadmill.TickSeconds) * Treadmill.TickSeconds
end

-- Pays the state's player for helping since the last time, as often as it pays and for no time, in a world
-- where they do.
function SimExtras.help(state: SimState.State)
	local every = Help.WindowSeconds / Help.MostInWindow
	while state.world.helps and state.now - state.helpedAt >= every do
		state.helpedAt += every
		state.coins += HelpRules.coins(SimState.penRate(state))
	end
end

return SimExtras
