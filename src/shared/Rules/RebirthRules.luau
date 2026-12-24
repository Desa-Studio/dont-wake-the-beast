--!strict
-- RebirthRules: what the next rebirth asks for, whether a profile can rebirth, what a rebirth
-- resets and keeps, and how many carts the rebirths done give (decisions D73 and D74).
local Rebirth = require(script.Parent.Parent.Config.Rebirth)
local Profile = require(script.Parent.Parent.Types.Profile)
local Progress = require(script.Parent.Parent.Types.Progress)

type Profile = Profile.Profile

-- The one upgrade a rebirth keeps: the pen keeps the room for the beasts it keeps (spec, D21).
local KEPT_UPGRADE = "Pen"

local RebirthRules = {}

-- Returns what rebirth `rebirths + 1` asks for, or nil once every rebirth is done.
function RebirthRules.next(rebirths: number): Rebirth.RebirthStep?
	return Rebirth.Steps[rebirths + 1]
end

-- Returns whether `profile` can rebirth and, when it cannot, why: `max_rebirths`, `needs_speed`
-- or `needs_coins`, checked in that order (D73). Carrying and training are not in the profile:
-- the service checks them.
function RebirthRules.canRebirth(profile: Profile): (boolean, Progress.RebirthRefusal?)
	local step = RebirthRules.next(profile.rebirths)
	if step == nil then
		return false, "max_rebirths"
	end
	-- Written as `not >=` so that a value that is not a number to compare (NaN) refuses too.
	if not (profile.speed >= step.Speed) then
		return false, "needs_speed"
	end
	if not (profile.coins >= step.Coins) then
		return false, "needs_coins"
	end
	return true, nil
end

-- Returns how much of the next rebirth a player has, from 0 to 1: the worse of the two parts, their Speed
-- and their coins, so that it never promises more than there is. Nil once every rebirth is done.
function RebirthRules.progress(rebirths: number, speed: number, coins: number): number?
	local step = RebirthRules.next(rebirths)
	return if step then math.clamp(math.min(speed / step.Speed, coins / step.Coins), 0, 1) else nil
end

-- Returns a copy of `value` that shares no table with it. A profile is a tree, never a cycle.
-- Reason: copies a profile as a plain tree, so a field the Profile type does not have yet is kept.
local function copyDeep(value: { [any]: any }): { [any]: any }
	local copy = {}
	for key, inner in value do
		copy[key] = if type(inner) == "table" then copyDeep(inner) else inner
	end
	return copy
end

-- Returns the profile `profile` becomes after one rebirth, as a new table: Speed, coins, coins on
-- the pen and every upgrade but Pen at 0, the pen settled at `now` (a Unix time), one rebirth
-- more, and everything else, a field a later version adds too, as it was. `profile` is not
-- changed. Throws when `profile` cannot rebirth.
function RebirthRules.apply(profile: Profile, now: number): Profile
	local can, refusal = RebirthRules.canRebirth(profile)
	if not can then
		error(`RebirthRules.apply: the profile cannot rebirth ({tostring(refusal)})`, 2)
	end
	-- Reason: the copy is the same tree as the profile it comes from.
	local reborn: Profile = copyDeep(profile :: any) :: any
	reborn.speed = 0
	reborn.coins = 0
	reborn.uncollected = 0
	reborn.settledAt = now
	-- Every upgrade the profile holds, one added later too, goes back to 0 but Pen.
	-- Reason: the upgrade levels are read by name.
	local levels = (reborn.upgrades :: any) :: { [string]: number }
	for name in levels do
		if name ~= KEPT_UPGRADE then
			levels[name] = 0
		end
	end
	reborn.rebirths = profile.rebirths + 1
	return reborn
end

-- Returns how many carts a player has after `rebirths` rebirths: one for every rebirth with a cart
-- done (D74). The carts are not saved; they follow from the rebirths.
function RebirthRules.cartsFor(rebirths: number): number
	local carts = 0
	for index = 1, math.min(rebirths, #Rebirth.Steps) do
		if Rebirth.Steps[index].Cart then
			carts += 1
		end
	end
	return carts
end

return RebirthRules
