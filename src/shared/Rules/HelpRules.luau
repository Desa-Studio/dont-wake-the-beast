--!strict
-- HelpRules: what calming the beast of another player pays, and how often (spec 009, B); and how often one saved
-- at the last moment is news for the whole server (spec 010, Q).
local Config = require(script.Parent.Parent.Config.Help)

-- A help that was paid: to whom it was given, a UserId, and when.
export type Paid = { read to: number, read at: number }

-- A rescue the server was told of: the UserIds of who helped and who carried, and when.
export type Told = { read helper: number, read carrier: number, read at: number }

local HelpRules = {}

-- How far who carries a beast and walks at `speed` studs per second may be for a help asked for beside them to
-- begin and go on: they need a moment to read it and stop.
function HelpRules.reach(speed: number): number
	return math.clamp(speed * Config.KeepSeconds, Config.KeepStuds, Config.SeeStuds)
end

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

-- Whether the server is told that `helper` saved the beast of `carrier` at `now`, when it was already `told` of
-- those: not twice in a minute, nor of the same two, whoever helped, for a while.
function HelpRules.isNews(told: { Told }, helper: number, carrier: number, now: number): boolean
	for _, one in told do
		local isSame = one.helper == helper and one.carrier == carrier
			or one.helper == carrier and one.carrier == helper
		if now - one.at < (if isSame then Config.NewsAgainSeconds else Config.NewsSeconds) then
			return false
		end
	end
	return true
end

return HelpRules
