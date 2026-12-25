--!strict
-- HelpPauses: who has to wait before they begin again to help the same player, as they began a few times and did
-- not go through with it (spec 009, B-D10). By UserId, so that leaving and coming back does not start it over.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HelpRules = require(ReplicatedStorage.Shared.Rules.HelpRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local Meters = require(script.Parent.Meters)

type Session = Context.Session

local HelpPauses = {}

local ctx: Context.ServerContext
-- When each player cut short their helps to each other one of late, by the UserId of the one and of the other,
-- on the clock the clients share. No other module writes it.
local cuts: { [number]: { [number]: { number } } } = {}

-- Stores the context. Must not yield.
function HelpPauses.init(context: Context.ServerContext)
	ctx = context
end

-- Whether `helper` has to wait before they help `target` again.
function HelpPauses.isPaused(helper: Session, target: Session): boolean
	local of = cuts[helper.userId]
	local times = of and of[target.userId]
	return times ~= nil and HelpRules.pausedUntil(times, Meters.now()) ~= nil
end

-- Tells the client of `session` whom it has to wait to help, and until when; nothing without any.
function HelpPauses.publish(session: Session)
	local now = Meters.now()
	local pauses: { TripTypes.HelpPause } = {}
	for userId, times in cuts[session.userId] or {} do
		local untilAt = HelpRules.pausedUntil(times, now)
		if untilAt then
			table.insert(pauses, { userId = userId, at = untilAt })
		end
	end
	ctx.PlayerStateSync.set(session, "helpPauses", if #pauses > 0 then pauses else nil)
end

-- Forgets the cuts that do not count any more at `now`.
local function forgetOld(now: number)
	for helperId, of in cuts do
		for targetId, times in of do
			of[targetId] = if HelpRules.isCutOver(times, now) then nil else times
		end
		cuts[helperId] = if next(of) then of else nil
	end
end

-- `helper` began to help `target` and cut it short.
function HelpPauses.cut(helper: Session, target: Session)
	local now = Meters.now()
	forgetOld(now)
	local of = cuts[helper.userId] or {}
	cuts[helper.userId] = of
	of[target.userId] = HelpRules.withCut(of[target.userId] or {}, now)
	if HelpPauses.isPaused(helper, target) then
		HelpPauses.publish(helper)
	end
end

return HelpPauses
