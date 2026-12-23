--!strict
-- EffectsRules: how many effects show: what the player chose or, in Auto, what the device takes. Auto
-- starts by the quality saved on the device and drops to Low once, when the game goes slow for a
-- while (decision D98). Nothing here draws: SettingsControls hands the detail on.
local Config = require(script.Parent.Parent.Config.Effects)
local Creature = require(script.Parent.Parent.Types.Creature)
local Settings = require(script.Parent.Parent.Types.Settings)

export type Auto = {
	read detail: Creature.Detail,
	-- Seconds measured since the start.
	read age: number,
	-- How many seconds in a row the average has been slow.
	read slowFor: number,
	-- The mean of the seconds a frame takes.
	read average: number,
}

local EffectsRules = {}

-- What Auto means when the game starts, by the quality level saved on the device: from 1 to 10, or
-- nil when Roblox picks it.
function EffectsRules.start(savedQuality: number?): Auto
	local isLow = savedQuality ~= nil and savedQuality >= 1 and savedQuality <= Config.LowQualityMax
	return { detail = if isLow then "Low" else "High", age = 0, slowFor = 0, average = 0 }
end

-- Moves on one frame of `seconds`. Once Low it stays Low. The average weighs each frame by how long it
-- was, so it says the same at any pace, and it is ready when the time to load is over.
function EffectsRules.step(auto: Auto, seconds: number): Auto
	if auto.detail == "Low" or seconds > Config.HitchSeconds then
		return auto
	end
	local weight = 1 - math.exp(-seconds / Config.AverageSeconds)
	local average = auto.average + (seconds - auto.average) * weight
	local isSlow = auto.age >= Config.WarmupSeconds and average > Config.SlowFrameSeconds
	local slowFor = if isSlow then auto.slowFor + seconds else 0
	return {
		detail = if slowFor >= Config.SlowSeconds then "Low" else "High",
		age = auto.age + seconds,
		slowFor = slowFor,
		average = average,
	}
end

-- How much shows with `choice`: the player goes over the device.
function EffectsRules.detailFor(choice: Settings.EffectsChoice, auto: Auto): Creature.Detail
	return if choice == "Auto" then auto.detail else choice
end

return EffectsRules
