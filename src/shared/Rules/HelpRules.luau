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

-- From how far a help may be asked for of who walks at `speed` studs per second: within CalmDistance on the
-- screen of who helps, which shows the other one where they were a moment ago.
function HelpRules.askReach(speed: number): number
	return Trip.CalmDistance + speed * Config.LagSeconds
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

-- The times of `cuts`, when a player cut short their helps to the same one, with one more at `now`: only the last
-- CutsAllowed, which are what counts.
function HelpRules.withCut(cuts: { number }, now: number): { number }
	local from = math.max(1, #cuts - Config.CutsAllowed + 2)
	local kept = table.move(cuts, from, #cuts, 1, {})
	table.insert(kept, now)
	return kept
end

-- Until when who made `cuts` has to wait before they help that one again, nil when they may at `now`.
function HelpRules.pausedUntil(cuts: { number }, now: number): number?
	local last = cuts[#cuts]
	if #cuts < Config.CutsAllowed or last - cuts[1] > Config.CutsSeconds then
		return nil
	end
	local untilAt = last + Config.PauseSeconds
	return if now < untilAt then untilAt else nil
end

-- Whether `cuts` count for nothing any more at `now`.
function HelpRules.isCutOver(cuts: { number }, now: number): boolean
	local last = cuts[#cuts]
	return last == nil or now - last >= math.max(Config.CutsSeconds, Config.PauseSeconds)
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
