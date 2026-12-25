--!strict
-- HelpQuiet: whose helps to whom say nothing to who carries the beast, as the last few came to nothing (spec 012,
-- AM). By UserId, so that leaving and coming back does not start it over.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HelpRules = require(ReplicatedStorage.Shared.Rules.HelpRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Meters = require(script.Parent.Meters)

type Session = Context.Session

local HelpQuiet = {}

-- When the helps of each player to each other one came to nothing of late, by the UserId of the one and of the
-- other, on the clock the clients share. No other module writes it.
local misses: { [number]: { [number]: { number } } } = {}

-- Whether a help of `helper` to `target` that begins now says nothing to `target`.
function HelpQuiet.isQuiet(helper: Session, target: Session): boolean
	local of = misses[helper.userId]
	local times = of and of[target.userId]
	return times ~= nil and HelpRules.isQuiet(times, Meters.now())
end

-- Forgets the misses that do not count any more at `now`.
local function forgetOld(now: number)
	for helperId, of in misses do
		for targetId, times in of do
			of[targetId] = if HelpRules.isMissOver(times, now) then nil else times
		end
		misses[helperId] = if next(of) then of else nil
	end
end

-- A help of `helper` to `target` came to nothing.
function HelpQuiet.missed(helper: Session, target: Session)
	local now = Meters.now()
	forgetOld(now)
	local of = misses[helper.userId] or {}
	misses[helper.userId] = of
	of[target.userId] = HelpRules.withMiss(of[target.userId] or {}, now)
end

-- A help of `helper` to `target` was done: the ones before it do not count.
function HelpQuiet.done(helper: Session, target: Session)
	local of = misses[helper.userId]
	if of then
		of[target.userId] = nil
	end
end

return HelpQuiet
