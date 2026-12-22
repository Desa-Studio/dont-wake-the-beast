--!strict
-- Loose: the beasts that got loose and the notice of Sprint. A loose beast disappears
-- LooseSeconds after it got away; one that got away awake gets up and then runs across the map,
-- inside its bounds and round its rocks. A sleeping beast notices every player who sprints within
-- NoticeDistance of it, and that player alone cannot capture it for NoticeSeconds after the last
-- time it noticed them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Trip)
local LooseRules = require(ReplicatedStorage.Shared.Rules.LooseRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Context = require(ReplicatedStorage.Shared.Types.Context)

type Record = Beast.Record
type ServerContext = Context.ServerContext

-- What Loose asks of Beasts: to read the beasts, to move one and to let one disappear.
export type Hooks = {
	read records: () -> { [string]: Record },
	read moveTo: (beastId: string, position: Vector3, facing: Vector3) -> (),
	read expire: (beastId: string) -> (),
}

-- A loose beast: when it disappears and, if it runs, where it heads and since when it moves.
type Running = { expiresAt: number, heading: WorldLayout.Point?, movedAt: number }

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

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

-- Stores the context, what Loose asks of Beasts and the generator of the headings. Must not yield.
function Loose.init(context: ServerContext, beastHooks: Hooks, generator: Random)
	ctx, hooks, rng = context, beastHooks, generator
	ground = LooseRules.ground(SpawnRules.seedOf(context.deps))
end

-- The beast `beastId` got loose at `now`: it disappears LooseSeconds later and, if it has a
-- `flight`, runs once it got up, more or less the way that says.
function Loose.track(beastId: string, now: number, flight: Beast.Flight?)
	local off = if flight then flight.away else nil
	local away = if off then { x = off.X, z = off.Z } else nil
	loose[beastId] = {
		expiresAt = LooseRules.expiresAt(now),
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

-- Marks, for the player `userId` who sprints at `position`, every sleeping beast within
-- NoticeDistance.
local function markNear(now: number, userId: number, position: Vector3)
	for beastId, record in hooks.records() do
		if
			record.state == "Sleeping"
			and flatDistance(position, record.position) <= Config.NoticeDistance
		then
			local byUser = noticed[beastId] or {}
			noticed[beastId] = byUser
			byUser[userId] = now + Config.NoticeSeconds
		end
	end
end

-- Marks every sleeping beast within NoticeDistance of a player who sprints, for that player.
local function notice(now: number)
	forgetOld(now)
	for _, session in ctx.PlayerSession.all() do
		local position = if ctx.Movement.isSprinting(session)
			then ctx.Movement.positionOf(session)
			else nil
		if position then
			markNear(now, session.userId, position)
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
