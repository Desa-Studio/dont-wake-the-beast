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
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type ServerContext = Context.ServerContext
type Session = Context.Session

-- One impossible move: how far on the ground, in how many seconds, and when it was seen.
type Move = { studs: number, seconds: number, at: number }

-- Where the server last saw a player walking, and the warnings that player has.
type Guard = {
	pivot: CFrame?,
	position: Vector3?,
	at: number,
	-- Until when, on the server's clock, a new character moves without counting.
	graceUntil: number,
	-- When the last character appeared and when the last Movement.teleport was, if any; only
	-- the cancel warning reads them, to tell how a cancelled trip began.
	respawnedAt: number?,
	teleportedAt: number?,
	-- The warnings still within MoveWarnSeconds, oldest first.
	warnings: { Move },
}

local SCOPE = "Movement"
-- The fastest a player can walk, in studs per second.
local TOP_SPEED = Config.BaseWalkSpeed * Config.MaxFactor

local Watch = {}

local ctx: ServerContext
local putBack: Packages.Signal<Session>
-- One guard per open session. No other module writes it.
local guards: { [Session]: Guard } = {}

-- How far apart `from` and `to` are on the ground: falling is not moving.
local function groundStuds(from: Vector3, to: Vector3): number
	return math.sqrt((to.X - from.X) ^ 2 + (to.Z - from.Z) ^ 2)
end

-- Whether a walk explains that the player of `guard` is at `position` at `now`. So does anything
-- while there is nothing to compare with: no place seen yet, or a character just respawned.
local function isWalk(guard: Guard, position: Vector3, now: number): boolean
	local from = guard.position
	if from == nil or guard.pivot == nil or now < guard.graceUntil then
		return true
	end
	return groundStuds(from, position) <= TOP_SPEED * (now - guard.at) + Config.MoveSlack
end

-- Remembers `character` where it is as the last valid place of `guard`.
local function remember(guard: Guard, character: Model, position: Vector3, now: number)
	guard.pivot = character:GetPivot()
	guard.position = position
	guard.at = now
end

-- How long before `now` the event at `at` was, or `none` if there was none.
local function ago(at: number?, now: number, event: string, none: string): string
	return if at then string.format("the last %s was %.1f s before", event, now - at) else none
end

-- The moves that cancel a trip and what came before them, so that a cancel seen once in a
-- playtest can be told apart from a cheat.
local function describe(guard: Guard, now: number): string
	local moves = table.create(#guard.warnings)
	for _, move in guard.warnings do
		table.insert(moves, string.format("%.1f studs in %.2f s", move.studs, move.seconds))
	end
	local teleport = ago(guard.teleportedAt, now, "Movement.teleport", "no Movement.teleport")
	local respawn = ago(guard.respawnedAt, now, "respawn", "no respawn")
	return `{table.concat(moves, ", ")}; {teleport}; {respawn}`
end

-- Counts the warning `move` for `session`; the one that completes MoveWarnings cancels the trip.
local function warnOf(session: Session, guard: Guard, move: Move)
	Log.count(SCOPE, "impossible_move")
	local warnings = guard.warnings
	while warnings[1] and move.at - warnings[1].at >= Config.MoveWarnSeconds do
		table.remove(warnings, 1)
	end
	table.insert(warnings, move)
	if #warnings < Config.MoveWarnings then
		return
	end
	local detail = describe(guard, move.at)
	table.clear(warnings)
	Log.count(SCOPE, "trip_cancelled")
	Log.warn(
		SCOPE,
		`cancelled the trip of user {session.userId}: {Config.MoveWarnings} impossible moves in {Config.MoveWarnSeconds} s ({detail})`
	)
	ctx.Trip.cancel(session)
end

-- Stores dependencies and the signal to fire on every put-back. Must not yield.
function Watch.init(context: ServerContext, putBackSignal: Packages.Signal<Session>)
	ctx = context
	putBack = putBackSignal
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
		guard.respawnedAt = now
	end
end

-- The server moved the character of `session` on purpose (Movement.teleport): where it is now is
-- valid.
function Watch.teleported(session: Session, position: Vector3?, now: number)
	local guard = guards[session]
	local character = session.player.Character
	if guard and character and position then
		remember(guard, character, position, now)
		guard.teleportedAt = now
	end
end

-- Checks where the server has the player of `session` now, at `position` (nil without a
-- character), against where it last saw them. Only a player `carrying` a beast is judged; one
-- put back fires PutBack.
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
	local from, pivot = guard.position, guard.pivot
	if carrying and from and pivot and not isWalk(guard, position, now) then
		local studs, seconds = groundStuds(from, position), now - guard.at
		character:PivotTo(pivot)
		guard.at = now
		putBack:Fire(session)
		warnOf(session, guard, { studs = studs, seconds = seconds, at = now })
		return
	end
	remember(guard, character, position, now)
end

-- Whether a walk explains that the player of `session` is at `position` at `now`. It changes nothing:
-- whoever asks may run before the check that puts the player back.
function Watch.explains(session: Session, position: Vector3, now: number): boolean
	local guard = guards[session]
	return guard == nil or isWalk(guard, position, now)
end

return Watch
