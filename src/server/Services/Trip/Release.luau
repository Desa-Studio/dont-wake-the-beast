--!strict
-- Release: lets a carried beast go: where it lands and, if it is awake, how it runs off, out of the
-- way of whoever loses it. It remembers where each player was last seen, for when the character is
-- gone.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Log = require(ReplicatedStorage.Shared.Infra.Log)
local LooseRules = require(ReplicatedStorage.Shared.Rules.LooseRules)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Context = require(ReplicatedStorage.Shared.Types.Context)

type Session = Context.Session

local SCOPE = "Trip"

local Release = {}

local ctx: Context.ServerContext
-- Where each session's player was at the last check. No other module writes it.
local lastSeen: { [Session]: Vector3 } = {}
-- On which side of whoever loses it the next beast lands: they take turns, so that the awake ones
-- of a broken cart land apart.
local nextSide = 1
-- Where an awake one may land, from the seed of the server.
local ground: LooseRules.Ground

-- Stores the context. Must not yield.
function Release.init(context: Context.ServerContext)
	ctx = context
	ground = LooseRules.ground(SpawnRules.seedOf(context.deps))
end

-- Notes that the player of `session` is at `position`; without one, they are where they were.
function Release.saw(session: Session, position: Vector3?)
	lastSeen[session] = position or lastSeen[session]
end

-- Where the player of `session` was at the last check; nil before the first one.
function Release.lastSeen(session: Session): Vector3?
	return lastSeen[session]
end

-- Forgets where the player of `session` was: the session is closing.
function Release.forget(session: Session)
	lastSeen[session] = nil
end

-- Where a beast the player of `session` lets go lands: at `place` if that is on the map, at the
-- player, where the player was last seen, or where the beast was.
local function dropPoint(session: Session, beastId: string, place: Vector3?): Vector3
	if place and WorldLayout.isInside({ x = place.X, z = place.Z }) then
		return place
	end
	local position = ctx.Movement.positionOf(session) or lastSeen[session]
	local beast = ctx.Beasts.get(beastId)
	return position or (if beast then beast.position else Vector3.zero)
end

-- Where a beast that gets away awake from the player of `session`, at `at`, lands and how it
-- runs off: out of the player's way and of the rocks, or from `at` to anywhere without a character.
local function flightOf(session: Session, at: Vector3): (Vector3, Beast.Flight)
	local facing = ctx.Movement.facingOf(session)
	if facing == nil then
		return at, {}
	end
	local from, ahead = { x = at.X, z = at.Z }, { x = facing.X, z = facing.Z }
	local land, away = LooseRules.escape(from, ahead, nextSide, ground)
	nextSide = -nextSide
	local flight: Beast.Flight = { facing = facing, away = Vector3.new(away.x, 0, away.z) }
	return Vector3.new(land.x, at.Y, land.z), flight
end

-- Puts `beastId` down as `letGo` says. Returns false when Beasts refuses.
local function putDown(session: Session, beastId: string, sleep: number?, place: Vector3?): boolean
	local at: Vector3, flight: Beast.Flight? = dropPoint(session, beastId, place), nil
	if sleep == nil then
		at, flight = flightOf(session, at)
	end
	local isDown = ctx.Beasts.release(beastId, at, session.userId, flight)
	if isDown and sleep then
		ctx.Beasts.keepSleep(beastId, SleepRules.kept(sleep))
	end
	return isDown
end

-- Lets `beastId` go from the arms of `session`: asleep where the player is, with the `sleep` its bar
-- held, or awake beside their way without one; at `place` instead, if there is one. Returns false, and counts it, when Beasts refuses: the
-- beast was no longer Carried. One that throws is counted and leaves the world, as in a cancelled
-- trip: nobody carries it any more, and it must not stop the others of the same cargo.
function Release.letGo(session: Session, beastId: string, sleep: number?, place: Vector3?): boolean
	local ok, result = pcall(putDown, session, beastId, sleep, place)
	if not ok then
		Log.count(SCOPE, "let_go_failed")
		Log.warn(SCOPE, `letting go of {beastId} failed: {tostring(result)}`)
		Release.vanish({ beastId })
		return true
	elseif not result then
		Log.count(SCOPE, "release_failed")
	end
	return result == true
end

-- Takes `beastIds`, which nobody carries any more, out of the world, even one that got as far as
-- being loose. One that throws does not stop the others.
function Release.vanish(beastIds: { string })
	for _, beastId in beastIds do
		local ok, result = pcall(function(): boolean
			return ctx.Beasts.apply(beastId, "Cancelled") or ctx.Beasts.apply(beastId, "Expired")
		end)
		if not (ok and result) then
			Log.count(SCOPE, "vanish_failed")
			Log.warn(SCOPE, `{beastId} did not leave the world: {tostring(result)}`)
		end
	end
end

return Release
