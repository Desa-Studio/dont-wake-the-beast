--!strict
-- Watch: the net Movement keeps under Server Authority (decision D57). The engine already ignores
-- where a client says it is; this catches what the server itself gets wrong, such as a physics
-- push. A player who carries a beast and moved, on the ground, farther than any walk could since
-- the last check is put back where the server last saw them walking, and warned; MoveWarnings
-- warnings within MoveWarnSeconds cancel the trip.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Movement)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Context = require(ReplicatedStorage.Shared.Types.Context)

type ServerContext = Context.ServerContext
type Session = Context.Session

-- Where the server last saw a player walking, and the warnings that player has.
type Guard = {
	pivot: CFrame?,
	position: Vector3?,
	at: number,
	-- Until when, on the server's clock, a new character moves without counting.
	graceUntil: number,
	-- When each warning still within MoveWarnSeconds was given, oldest first.
	warnings: { number },
}

local SCOPE = "Movement"
-- The fastest a player can walk, in studs per second.
local TOP_SPEED = Config.BaseWalkSpeed * Config.MaxFactor

local Watch = {}

local ctx: ServerContext
-- One guard per open session. No other module writes it.
local guards: { [Session]: Guard } = {}

-- Whether the step from the guard's position to `position` is longer than a walk since then.
local function tooFar(guard: Guard, position: Vector3, now: number): boolean
	local from = guard.position
	if from == nil then
		return false
	end
	local reach = TOP_SPEED * (now - guard.at) + Config.MoveSlack
	return (position.X - from.X) ^ 2 + (position.Z - from.Z) ^ 2 > reach ^ 2
end

-- Remembers `character` where it is as the last valid place of `guard`.
local function remember(guard: Guard, character: Model, position: Vector3, now: number)
	guard.pivot = character:GetPivot()
	guard.position = position
	guard.at = now
end

-- Counts a warning for `session`; the one that completes MoveWarnings cancels the trip.
local function warnOf(session: Session, guard: Guard, now: number)
	Log.count(SCOPE, "impossible_move")
	local warnings = guard.warnings
	while warnings[1] and now - warnings[1] >= Config.MoveWarnSeconds do
		table.remove(warnings, 1)
	end
	table.insert(warnings, now)
	if #warnings < Config.MoveWarnings then
		return
	end
	table.clear(warnings)
	Log.count(SCOPE, "trip_cancelled")
	Log.warn(
		SCOPE,
		`cancelled the trip of user {session.userId}: {Config.MoveWarnings} impossible moves in {Config.MoveWarnSeconds} s`
	)
	ctx.Trip.cancel(session)
end

-- Stores dependencies. Must not yield.
function Watch.init(context: ServerContext)
	ctx = context
end

-- Starts watching `session` until it closes.
function Watch.track(session: Session)
	guards[session] = guards[session] or { at = 0, graceUntil = 0, warnings = {} }
	session.trove:Add(function()
		guards[session] = nil
	end)
end

-- A new character of `session` appeared at `now`, wherever it spawned: for RespawnGraceSeconds
-- its moves do not count.
function Watch.respawned(session: Session, now: number)
	local guard = guards[session]
	if guard then
		guard.pivot, guard.position = nil, nil
		guard.graceUntil = now + Config.RespawnGraceSeconds
	end
end

-- The server moved the character of `session` on purpose (Movement.teleport): where it is now is
-- valid.
function Watch.teleported(session: Session, position: Vector3?, now: number)
	local guard = guards[session]
	local character = session.player.Character
	if guard and character and position then
		remember(guard, character, position, now)
	end
end

-- Checks where the server has the player of `session` now, at `position` (nil without a
-- character), against where it last saw them. Only a player `carrying` a beast is judged.
function Watch.check(session: Session, position: Vector3?, carrying: boolean, now: number)
	local guard = guards[session]
	local character = session.player.Character
	if guard == nil then
		return
	end
	if character == nil or position == nil then
		guard.pivot, guard.position = nil, nil
		return
	end
	local judged = carrying and now >= guard.graceUntil
	if judged and guard.pivot and tooFar(guard, position, now) then
		character:PivotTo(guard.pivot)
		guard.at = now
		warnOf(session, guard, now)
		return
	end
	remember(guard, character, position, now)
end

return Watch
