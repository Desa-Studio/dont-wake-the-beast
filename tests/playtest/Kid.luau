--!strict
-- Kid: a made-up player who plays against the real server of the tests. It walks at the speed the server
-- gives its character and asks for things as a client does. What it does is a plain function that waits
-- with Kid.wait; Day resumes every kid once per tick, so several play in the same server at once.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MovementConfig = require(ReplicatedStorage.Shared.Config.Movement)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local PathRules = require(ReplicatedStorage.Shared.Rules.PathRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local FakeMarketplace = require(ReplicatedStorage.Tests.fakes.FakeMarketplace)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)
local Ground = require(script.Parent.Ground)

type Session = Context.Session
type Point = WorldLayout.Point

-- What nobody has to do and this kid does (Extras).
export type Extra = { read goals: boolean?, read bubbles: boolean?, read helps: boolean? }

export type Kid = {
	read h: ServerHarness.Harness,
	read rng: Random,
	-- Whom its requests may name: everybody who plays that day.
	read ids: { number },
	read id: number,
	read name: string,
	read ground: Ground.Ground,
	read extras: Extra,
	-- When it helps somebody again; nil before the first time.
	helpsAt: number?,
	-- Whether it looks where it goes, and calms what it carries.
	isCareful: boolean,
	-- Nil while the kid is out of the game.
	player: Player?,
	isDead: boolean,
	-- How many trips it brought home, and how many it lost.
	delivered: number,
	lost: number,
	-- How many times the server took each action and how many it answered each refusal.
	read taken: { [string]: number },
	read refused: { [string]: number },
	-- What it did, the latest last.
	read story: { string },
	-- What became of each receipt of what it paid.
	read receipts: { FakeMarketplace.Decision },
	-- The walks it could not finish: something held it where it was.
	read stuck: { string },
}

-- The length of a tick, in seconds: the pace of the checks of the server.
local TICK = 0.2
local GROUND = 3
-- The slowest walk there is, in studs per second, and how long a walk may take past what it explains.
local SLOWEST = MovementConfig.BaseWalkSpeed * MovementConfig.MinFactor * (1 - TripConfig.MudSlow)
local WALK_SLACK = 5
-- How many seconds a careful kid goes along what is in its way before it walks through it.
local PATIENCE = 3
-- How much of the story is kept.
local STORY = 40

local Kid = {}

Kid.TICK = TICK

-- A kid who is not in the game yet, with the luck of `seed`.
function Kid.new(
	h: ServerHarness.Harness,
	options: {
		id: number,
		name: string,
		seed: number,
		ids: { number },
		ground: Ground.Ground,
		isCareful: boolean,
		extras: Extra?,
	}
): Kid
	return {
		h = h,
		rng = Random.new(options.seed),
		ids = options.ids,
		id = options.id,
		name = options.name,
		ground = options.ground,
		isCareful = options.isCareful,
		extras = options.extras or {},
		helpsAt = nil,
		player = nil,
		isDead = false,
		delivered = 0,
		lost = 0,
		taken = {},
		refused = {},
		story = {},
		receipts = {},
		stuck = {},
	}
end

-- Notes `line` in the story of `kid`.
function Kid.note(kid: Kid, line: string)
	if #kid.story >= STORY then
		table.remove(kid.story, 1)
	end
	table.insert(kid.story, string.format("%.1f %s", kid.h.clock:now(), line))
end

-- Lets `seconds` pass for `kid`, one tick at least.
function Kid.wait(kid: Kid, seconds: number)
	local wakes = kid.h.clock:now() + seconds
	repeat
		coroutine.yield()
	until kid.h.clock:now() >= wakes
end

-- Whether it happens this time: `chance` from 0 to 1.
function Kid.flips(kid: Kid, chance: number): boolean
	return kid.rng:NextNumber() < chance
end

-- The session of `kid`, or nil while it is out of the game.
function Kid.sessionOf(kid: Kid): Session?
	return if kid.player then kid.h.ctx.PlayerSession.get(kid.player) else nil
end

-- Enters the game, for the first time with the profile `saved` or again with the one it left.
function Kid.enter(kid: Kid, saved: PenSteps.Saved?)
	local h = kid.h
	if saved then
		h.store:seed(PenSteps.keyOf(kid.id), PenSteps.profile(saved))
	end
	local player = h.players:join(kid.id)
	h.store:answer()
	h.players:spawn(player)
	kid.player, kid.isDead = player, false
	Kid.note(kid, "enters")
end

-- Leaves the game, wherever it is and whatever it is doing.
function Kid.leave(kid: Kid)
	local player = kid.player
	if player then
		Kid.note(kid, "leaves")
		kid.player, kid.isDead = nil, false
		kid.h.players:leave(player)
	end
end

-- Its character dies, and nothing more until Kid.respawn.
function Kid.die(kid: Kid)
	if kid.player and not kid.isDead then
		Kid.note(kid, "dies")
		kid.isDead = true
		ServerHarness.die(kid.h, kid.player)
	end
end

function Kid.respawn(kid: Kid)
	if kid.player then
		kid.isDead = false
		kid.h.players:spawn(kid.player)
	end
end

-- Jumps on the spot, as the engine reports it.
function Kid.jump(kid: Kid)
	if kid.player and not kid.isDead then
		ServerHarness.jump(kid.h, kid.player)
	end
end

-- Sends the action `name`. Returns whether the server took it, and the code of a refusal.
function Kid.ask(kid: Kid, name: string, args: Context.ActionArgs?): (boolean, string)
	local session = Kid.sessionOf(kid)
	if session == nil then
		return false, "away"
	end
	local answer = ServerHarness.act(kid.h, session, name, args or {})
	if answer.ok then
		kid.taken[name] = (kid.taken[name] or 0) + 1
		Kid.note(kid, name)
		return true, ""
	end
	local refusal = `{name} {answer.code}`
	kid.refused[refusal] = (kid.refused[refusal] or 0) + 1
	Kid.note(kid, refusal)
	return false, answer.code
end

-- Where `kid` stands; nil while it is out of the game or dead.
function Kid.positionOf(kid: Kid): Vector3?
	local session = Kid.sessionOf(kid)
	return if session and not kid.isDead then kid.h.ctx.Movement.positionOf(session) else nil
end

-- The plot of `kid`, who is in the game.
function Kid.plotOf(kid: Kid): WorldLayout.Plot
	local session = assert(Kid.sessionOf(kid), "expected a kid in the game")
	return WorldLayout.plot(assert(kid.h.ctx.World.plotOf(session), "expected a plot"))
end

-- How many beasts `kid` carries.
function Kid.cargoOf(kid: Kid): number
	local session = Kid.sessionOf(kid)
	return if session then kid.h.ctx.Trip.countOf(session) else 0
end

-- One tick of a walk towards `to`, as fast as the server lets the character go, round what is rough on
-- the ground if it `looks`.
local function stepTo(kid: Kid, at: Vector3, to: Point, distance: number, looks: boolean)
	local character = assert(assert(kid.player).Character, "expected a character")
	local humanoid = assert(character:FindFirstChildOfClass("Humanoid"), "expected a Humanoid")
	local along = math.min(distance, humanoid.WalkSpeed * TICK)
	local way = Vector3.new(to.x - at.X, 0, to.z - at.Z).Unit
	local place: Point = { x = at.X + way.X * along, z = at.Z + way.Z * along }
	if looks and Kid.cargoOf(kid) > 0 then
		place = Ground.step(kid.ground, { x = at.X, z = at.Z }, place, along)
	end
	character:PivotTo(CFrame.lookAlong(Vector3.new(place.x, GROUND, place.z), way))
end

-- Walks in a straight line to `near` studs of `to`, as Kid.walkTo.
local function walkStraight(kid: Kid, to: Point, near: number, stop: (() -> boolean)?): boolean
	local limit: number? = nil
	-- The nearest it has been, and when: who does not get any nearer stops looking where it steps.
	local nearest, nearedAt = math.huge, kid.h.clock:now()
	while true do
		local at = Kid.positionOf(kid)
		if at == nil or (stop and stop()) then
			return false
		end
		local distance = math.sqrt((to.x - at.X) ^ 2 + (to.z - at.Z) ^ 2)
		if distance <= near then
			return true
		end
		local now = kid.h.clock:now()
		limit = limit or now + distance / SLOWEST + WALK_SLACK
		if limit and now > limit then
			table.insert(kid.stuck, `{kid.name} cannot walk from {at} to {to.x}, {to.z}`)
			return false
		end
		if distance < nearest - 0.1 then
			nearest, nearedAt = distance, now
		end
		stepTo(kid, at, to, distance, kid.isCareful and now - nearedAt < PATIENCE)
		Kid.wait(kid, 0)
	end
end

-- Walks to `near` studs of `to`, half of one by default, round what is in the way. Returns whether it got
-- there: not when it dies or leaves, when `stop` says so, or when it takes longer than the slowest walk.
function Kid.walkTo(kid: Kid, to: Point, near: number?, stop: (() -> boolean)?): boolean
	local session, at = Kid.sessionOf(kid), Kid.positionOf(kid)
	if session == nil or at == nil then
		return false
	end
	if kid.h.ctx.Treadmill.isTraining(session) then
		Kid.ask(kid, "TreadmillDismount")
		Kid.wait(kid, 0)
	end
	local way = PathRules.around({ x = at.X, z = at.Z }, to, kid.ground.solid)
	for index = 2, #way do
		local reach = if index == #way then near or 0.5 else 0.5
		if not walkStraight(kid, way[index], reach, stop) then
			return false
		end
	end
	return true
end

return Kid
