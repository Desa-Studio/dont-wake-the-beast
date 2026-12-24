--!strict
-- Helpers: who calms the giant now and for how long each one did. A player asks once and calms it while
-- they stand still where Rules/GiantRules says; asked for by who still slides, it begins when they stop, as
-- a Calm does. Only the server counts, by its own clock, so asking many times gives nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local GiantRules = require(ReplicatedStorage.Shared.Rules.GiantRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)

type Session = Context.Session

-- Where a player was in the last frame, when they last moved and when they asked. `origin` is where they
-- stand while they calm it; nil until they stop.
type Helper = { position: Vector3, at: number, movedAt: number, askedAt: number, origin: Vector3? }

local Helpers = {}

local ctx: Context.ServerContext
-- Those who asked, and the seconds each one helped. No other module writes them.
local helpers: { [Session]: Helper } = {}
local seconds: { [Session]: number } = {}

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

-- Where the player of `session` is, or nil without a character that lives.
local function placeOf(session: Session): Vector3?
	local character = session.player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return if humanoid and humanoid.Health > 0 then ctx.Movement.positionOf(session) else nil
end

-- Stores the context. Must not yield.
function Helpers.init(context: Context.ServerContext)
	ctx = context
end

-- The player of `session` wants to calm the giant `name`. Returns why they cannot, or nil.
function Helpers.ask(session: Session, name: string, now: number): string?
	local position = placeOf(session)
	if position == nil then
		return "not_available"
	elseif ctx.Trip.countOf(session) > 0 then
		return "carrying"
	elseif not GiantRules.canCalm(name, position) then
		return "too_far"
	end
	if helpers[session] == nil then
		helpers[session] = { position = position, at = now, movedAt = now, askedAt = now }
	end
	return nil
end

-- The player of `session` does not calm it any more. What they helped stays.
function Helpers.stop(session: Session)
	helpers[session] = nil
end

-- Forgets a session that is closing.
function Helpers.forget(session: Session)
	helpers[session], seconds[session] = nil, nil
end

-- Forgets everybody: another giant begins, or this one ended.
function Helpers.clear()
	table.clear(helpers)
	table.clear(seconds)
end

-- Notes where `helper` is now and whether they moved. A frame in which the engine did not move anybody is
-- no rest.
local function follow(helper: Helper, position: Vector3, now: number)
	if now <= helper.at then
		return
	end
	local studs = flatDistance(position, helper.position)
	if studs > TripConfig.CalmRestSpeed * (now - helper.at) then
		helper.movedAt = now
	end
	helper.position, helper.at = position, now
end

-- Whether `helper`, at `position`, goes on: begins to calm it once they stop, and keeps at it while they
-- stay where they began.
local function goesOn(helper: Helper, position: Vector3, now: number): boolean
	local origin = helper.origin
	if origin then
		return flatDistance(position, origin) <= TripConfig.CalmMoveTolerance
	elseif now - helper.movedAt >= TripConfig.CalmRestSeconds then
		helper.origin = position
		return true
	end
	return now - helper.askedAt <= TripConfig.CalmSettleSeconds
end

-- Lets go of those who cannot go on with the giant `name`, and begins with those who stopped.
function Helpers.watch(name: string, now: number)
	for session, helper in helpers do
		local position = placeOf(session)
		if
			position == nil
			or ctx.Trip.countOf(session) > 0
			or not GiantRules.canCalm(name, position)
		then
			helpers[session] = nil
			continue
		end
		follow(helper, position, now)
		if not goesOn(helper, position, now) then
			helpers[session] = nil
		end
	end
end

-- Whether the player of `session` calms it now.
function Helpers.isCalming(session: Session): boolean
	local helper = helpers[session]
	return helper ~= nil and helper.origin ~= nil
end

-- How many calm it now.
function Helpers.count(): number
	local count = 0
	for _, helper in helpers do
		if helper.origin then
			count += 1
		end
	end
	return count
end

-- Adds `elapsed` seconds to what each one who calms it now helped.
function Helpers.credit(elapsed: number)
	for session, helper in helpers do
		if helper.origin then
			seconds[session] = (seconds[session] or 0) + elapsed
		end
	end
end

-- For how long the player of `session` helped.
function Helpers.secondsOf(session: Session): number
	return seconds[session] or 0
end

return Helpers
