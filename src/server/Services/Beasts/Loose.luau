--!strict
-- Loose: the beasts that got loose and the notice of Sprint. A loose beast disappears
-- LooseSeconds after it got away; one that got away awake gets up and then runs across the map,
-- inside its bounds and round its rocks. A sleeping beast notices every player who sprints within
-- NoticeDistance of it, at a check or on the way between two, and that player alone cannot capture
-- it for NoticeSeconds after the last time it noticed them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Trip)
local LooseRules = require(ReplicatedStorage.Shared.Rules.LooseRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ZoneRules = require(ReplicatedStorage.Shared.Rules.ZoneRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Context = require(ReplicatedStorage.Shared.Types.Context)

type Record = Beast.Record
type ServerContext = Context.ServerContext
type Session = Context.Session

-- What Loose asks of Beasts: to read the beasts, to move one, to let one disappear and to tell of a player that
-- one has just heard.
export type Hooks = {
	read records: () -> { [string]: Record },
	read moveTo: (beastId: string, position: Vector3, facing: Vector3) -> (),
	read expire: (beastId: string) -> (),
	read heard: (session: Session) -> (),
}

-- A loose beast: when it disappears and, if it runs, where it heads and since when it moves.
type Running = { expiresAt: number, heading: WorldLayout.Point?, movedAt: number }

-- Where a player who sprinted at the last check was then, and with which character.
type Runner = { character: Model?, at: WorldLayout.Point }

local Loose = {}

local ctx: ServerContext
local hooks: Hooks
local rng: Random
-- Where they may run, from the seed of the server.
local ground: LooseRules.Ground
-- The loose beasts, and until when each player noticed each beast, by beast. No other module
-- writes them.
local loose: { [string]: Running } = {}
local noticed: { [string]: { [number]: number } } = {}

-- Who sprinted at the last check: where their way to this one starts. No other module writes it.
local runners: { [Session]: Runner } = {}

-- Stores the context, what Loose asks of Beasts and the generator of the headings. Must not yield.
function Loose.init(context: ServerContext, beastHooks: Hooks, generator: Random)
	ctx, hooks, rng = context, beastHooks, generator
	ground = LooseRules.ground(SpawnRules.seedOf(context.deps))
end

-- The beast `beastId` got loose at `now`: it disappears LooseSeconds later, more if it is a Legendary, and, if it has a
-- `flight`, runs once it got up, more or less the way that says.
function Loose.track(beastId: string, now: number, flight: Beast.Flight?)
	local off = if flight then flight.away else nil
	local away = if off then { x = off.X, z = off.Z } else nil
	local record = hooks.records()[beastId]
	loose[beastId] = {
		expiresAt = LooseRules.expiresAt(now, if record then record.species else nil),
		heading = if flight then LooseRules.heading(rng, away) else nil,
		movedAt = now + Config.LooseRiseSeconds,
	}
end

-- The beast `beastId` is no longer loose.
function Loose.forget(beastId: string)
	loose[beastId] = nil
end

-- The beast `beastId` left the server: its notices go too.
function Loose.drop(beastId: string)
	loose[beastId] = nil
	noticed[beastId] = nil
end

-- Until when, on the server's clock, the player `userId` has noticed `beastId`; nil if never.
function Loose.noticedUntil(beastId: string, userId: number): number?
	local byUser = noticed[beastId]
	return byUser and byUser[userId]
end

-- Forgets the notices that ran out by `now`.
local function forgetOld(now: number)
	for beastId, byUser in noticed do
		for userId, untilAt in byUser do
			if untilAt <= now then
				byUser[userId] = nil
			end
		end
		if next(byUser) == nil then
			noticed[beastId] = nil
		end
	end
end

-- Marks, for the player `userId` who sprinted `from → to`, every sleeping beast that way passed
-- within NoticeDistance of, but those that sleep for another player. Returns whether one of them did not know about them.
local function markNear(
	now: number,
	userId: number,
	from: WorldLayout.Point,
	to: WorldLayout.Point
): boolean
	local isNews = false
	for beastId, record in hooks.records() do
		local at = { x = record.position.X, z = record.position.Z }
		if record.laidFor and record.laidFor ~= userId then
			continue
		end
		if record.state == "Sleeping" and ZoneRules.gap(at, from, to) <= Config.NoticeDistance then
			local byUser = noticed[beastId] or {}
			noticed[beastId] = byUser
			isNews = isNews or byUser[userId] == nil
			byUser[userId] = now + Config.NoticeSeconds
		end
	end
	return isNews
end

-- The server moved the player of `session`, who did not run there: their way starts again.
function Loose.moved(session: Session)
	runners[session] = nil
end

-- Marks, for every player who sprints, the sleeping beasts near their way since the last check. The
-- way of one who did not sprint then, or had another character, starts where they are.
local function notice(now: number)
	forgetOld(now)
	for session in runners do
		-- Nobody sprints in a session that closed.
		if not ctx.Movement.isSprinting(session) then
			runners[session] = nil
		end
	end
	for _, session in ctx.PlayerSession.all() do
		local position = if ctx.Movement.isSprinting(session)
			then ctx.Movement.positionOf(session)
			else nil
		if position then
			local character, last = session.player.Character, runners[session]
			local to = { x = position.X, z = position.Z }
			local from = if last and last.character == character then last.at else to
			if markNear(now, session.userId, from, to) then
				hooks.heard(session)
			end
			runners[session] = { character = character, at = to }
		end
	end
end

-- Lets every loose beast whose time is up disappear. Runs every frame, so that no capture lands
-- on a beast whose time ran out between two checks.
function Loose.expire(now: number)
	local records = hooks.records()
	for beastId, running in loose do
		if now >= running.expiresAt or records[beastId] == nil then
			hooks.expire(beastId)
			loose[beastId] = nil
		end
	end
end

-- Moves the loose beasts that run, each facing where it heads.
local function runLoose(now: number)
	local records = hooks.records()
	for beastId, running in loose do
		local record = records[beastId]
		if record and running.heading and now > running.movedAt then
			local from = { x = record.position.X, z = record.position.Z }
			local seconds = now - running.movedAt
			local at, heading = LooseRules.run(from, running.heading, seconds, ground)
			running.heading, running.movedAt = heading, now
			local to = Vector3.new(at.x, record.position.Y, at.z)
			hooks.moveTo(beastId, to, Vector3.new(heading.x, 0, heading.z))
		end
	end
end

-- The check of Beasts: notices first, then the loose beasts.
function Loose.check(now: number)
	notice(now)
	runLoose(now)
end

return Loose
