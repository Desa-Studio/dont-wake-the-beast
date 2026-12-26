--!strict
-- HelpRules: what calming the beast of another player pays, and how often (spec 009, B); and how often one saved
-- at the last moment is news for the whole server (spec 010, Q).
local Config = require(script.Parent.Parent.Config.Help)
local Trip = require(script.Parent.Parent.Config.Trip)

-- A help that was paid: to whom it was given, a UserId, and when.
export type Paid = { read to: number, read at: number }

-- A rescue the server was told of: the UserIds of who helped and who carried, and when.
export type Told = { read helper: number, read carrier: number, read at: number }

local HelpRules = {}

-- Whether a Calm of another player would help a carried beast in `mood`: one that woke up in the arms, and not in a
-- cart, only waits for a Second Chance, when nobody can calm it.
function HelpRules.isInNeed(mood: unknown, isInCart: boolean): boolean
	return mood == "Restless" or (mood == "Awake" and isInCart)
end

-- From how far a help may be asked for of who walks at `speed` studs per second: within CalmDistance on the
-- screen of who helps, which shows the other one where they were a moment ago.
function HelpRules.askReach(speed: number): number
	return Trip.CalmDistance + speed * Trip.LagSeconds
end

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

-- Whether `misses` count for nothing any more at `now`.
function HelpRules.isMissOver(misses: { number }, now: number): boolean
	local last = misses[#misses]
	return last == nil or now - last >= Config.MissesSeconds
end

-- Whether the next help after `misses` says nothing at `now` to who carries the beast.
function HelpRules.isQuiet(misses: { number }, now: number): boolean
	return #misses >= Config.MissesAllowed
		and misses[#misses] - misses[1] <= Config.MissesSeconds
		and not HelpRules.isMissOver(misses, now)
end

-- The times of `misses`, when helps of one player to another came to nothing, with one more at `now`: only the last
-- MissesAllowed, which are what counts. One more while they are quiet starts MissesSeconds over.
function HelpRules.withMiss(misses: { number }, now: number): { number }
	if HelpRules.isQuiet(misses, now) then
		return table.create(Config.MissesAllowed, now)
	end
	local from = math.max(1, #misses - Config.MissesAllowed + 2)
	local kept = table.move(misses, from, #misses, 1, {})
	table.insert(kept, now)
	return kept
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
