--!strict
-- EffectsRules: how many effects show: what the player chose or, in Auto, what the device takes. Auto
-- starts by the quality saved on the device and drops to Low once, when the game goes slow for a
-- while (decision D98). A phone whose player saved none starts in Low, so it comes in light, and goes
-- up once if it runs well. Nothing here draws: SettingsControls hands the detail on.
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
	-- How many seconds in a row the average has been fast, or nil when it does not go up by itself.
	read fastFor: number?,
}

local EffectsRules = {}

-- What Auto means when the game starts, by the quality level saved on the device, from 1 to 10, or nil
-- when Roblox picks it, and by whether it is a phone or a tablet.
function EffectsRules.start(savedQuality: number?, isTouch: boolean?): Auto
	local isSaved = savedQuality ~= nil and savedQuality >= 1
	local mayRise = isTouch == true and not isSaved
	local isLow = mayRise or (isSaved and savedQuality :: number <= Config.LowQualityMax)
	return {
		detail = if isLow then "Low" else "High",
		age = 0,
		slowFor = 0,
		average = 0,
		fastFor = if mayRise then 0 else nil,
	}
end

-- Moves on one frame of `seconds`. What drops stays Low; what started in Low on a phone goes up once.
-- The average weighs each frame by how long it was, so it says the same at any pace, and it is ready
-- when the time to load is over.
function EffectsRules.step(auto: Auto, seconds: number): Auto
	local isLow = auto.detail == "Low"
	if (isLow and auto.fastFor == nil) or seconds > Config.HitchSeconds then
		return auto
	end
	local weight = 1 - math.exp(-seconds / Config.AverageSeconds)
	local average = auto.average + (seconds - auto.average) * weight
	local isLoaded = auto.age >= Config.WarmupSeconds
	local isSlow = isLoaded and average > Config.SlowFrameSeconds
	local slowFor = if isSlow and not isLow then auto.slowFor + seconds else 0
	local fastFor: number? = nil
	if isLow then
		local isFast = isLoaded and average < Config.FastFrameSeconds
		fastFor = if isFast then (auto.fastFor or 0) + seconds else 0
	end
	local rises = fastFor ~= nil and fastFor >= Config.FastSeconds
	local isHigh = if isLow then rises else slowFor < Config.SlowSeconds
	return {
		detail = if isHigh then "High" else "Low",
		age = auto.age + seconds,
		slowFor = slowFor,
		average = average,
		fastFor = if rises then nil else fastFor,
	}
end

-- How much shows with `choice`: the player goes over the device.
function EffectsRules.detailFor(choice: Settings.EffectsChoice, auto: Auto): Creature.Detail
	return if choice == "Auto" then auto.detail else choice
end

return EffectsRules
