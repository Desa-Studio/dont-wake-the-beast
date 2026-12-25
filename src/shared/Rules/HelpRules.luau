--!strict
-- HelpRules: what calming the beast of another player pays, and how often (spec 009, B).
local Config = require(script.Parent.Parent.Config.Help)

-- A help that was paid: to whom it was given, a UserId, and when.
export type Paid = { read to: number, read at: number }

local HelpRules = {}

-- The coins it pays a player whose pen makes `rate` coins per second.
function HelpRules.coins(rate: number): number
	return math.max(math.floor(rate * Config.RewardSeconds), Config.RewardMin)
end

-- Those of `paid` that still count at `now`.
function HelpRules.recent(paid: { Paid }, now: number): { Paid }
	local recent = {}
	for _, one in paid do
		if now - one.at < Config.WindowSeconds then
			table.insert(recent, one)
		end
	end
	return recent
end

-- Whether helping the player `userId` at `now` pays whoever was already `paid` for those.
function HelpRules.isPaid(paid: { Paid }, userId: number, now: number): boolean
	local recent = HelpRules.recent(paid, now)
	for _, one in recent do
		if one.to == userId and now - one.at < Config.SamePersonSeconds then
			return false
		end
	end
	return #recent < Config.MostInWindow
end

return HelpRules
