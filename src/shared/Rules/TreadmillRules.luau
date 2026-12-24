--!strict
-- TreadmillRules: how much Speed a player gains per second and their Speed while they train, as a
-- function of time (decisions D71 and D72). The level of the treadmill is the number of rebirths.
local Treadmill = require(script.Parent.Parent.Config.Treadmill)
local Progress = require(script.Parent.Parent.Types.Progress)

local TreadmillRules = {}

-- The row of treadmill level `level`. Throws when `level` is not a whole number from 0 to the last.
local function levelRow(level: number, caller: string): Treadmill.TreadmillLevel
	local last = #Treadmill.Levels - 1
	if not (level >= 0 and level <= last and level % 1 == 0) then
		error(
			`TreadmillRules.{caller}: the level must be a whole number from 0 to {last}, got {level}`,
			3
		)
	end
	return Treadmill.Levels[level + 1]
end

-- Speed per second at treadmill `level`, times the ladder step, VIP and the Energy Drink.
function TreadmillRules.gainPerSecond(
	level: number,
	ladder: number,
	vip: boolean,
	drinkActive: boolean
): number
	local row = levelRow(level, "gainPerSecond")
	if table.find(Treadmill.Ladder, ladder) == nil then
		local steps = table.concat(Treadmill.Ladder, ", ")
		error(
			`TreadmillRules.gainPerSecond: the ladder step must be one of {steps}, got {ladder}`,
			2
		)
	end
	local vipFactor = if vip then Treadmill.VipFactor else 1
	local drinkFactor = if drinkActive then Treadmill.DrinkFactor else 1
	return row.SpeedPerSecond * ladder * vipFactor * drinkFactor
end

-- Speed of `training` at server time `now`: DrinkFactor times `rate` until `boostedUntil`, `rate`
-- after it, and never less than the Speed it started from.
function TreadmillRules.speedAt(training: Progress.Training, now: number): number
	local boostedEnd = math.min(now, training.boostedUntil)
	local boosted = math.max(0, boostedEnd - training.at)
	local plain = math.max(0, now - math.max(training.at, training.boostedUntil))
	return training.speed + Treadmill.DrinkFactor * training.rate * boosted + training.rate * plain
end

-- When an Energy Drink bought at `now` runs out: DrinkSeconds after the one running, or after now.
function TreadmillRules.extendDrink(drinkUntil: number, now: number): number
	return math.max(drinkUntil, now) + Treadmill.DrinkSeconds
end

-- What an Energy Drink costs at treadmill `level`, in coins.
function TreadmillRules.drinkPrice(level: number): number
	return levelRow(level, "drinkPrice").DrinkPrice
end

return TreadmillRules
