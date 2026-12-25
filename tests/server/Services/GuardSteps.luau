--!strict
-- What the specs of Guards do before they look: boot with mothers, have a player take a beast, run away from
-- its mother and read what they were told.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Guards)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local expect = JestGlobals.expect

type Session = Context.Session
type Harness = ServerHarness.Harness

local GuardSteps = {}

-- In Meadow, far from every pothole.
GuardSteps.MEADOW = Vector3.new(0, 3, -300)
-- Speed for an easy way home from there with a Rare.
GuardSteps.TRAINED = 1000

function GuardSteps.guards(h: Harness): { Model }
	local found: { Model } = {}
	for _, item in h.root:GetDescendants() do
		if item:IsA("Model") and CollectionService:HasTag(item, "Guard") then
			table.insert(found, item)
		end
	end
	return found
end

-- Boots with every mother awake, or as many as `chance`.
function GuardSteps.boot(chance: number?): Harness
	return ServerHarness.boot({ world = true, guards = chance or 1 })
end

-- The player of `session` captures a beast of `species` beside them.
function GuardSteps.capture(h: Harness, session: Session, species: string)
	local beastId = h.ctx.Beasts.spawn(species, GuardSteps.MEADOW)
	ServerHarness.act(h, session, "CaptureStart", { beastId = beastId })
	h.clock:advance(TripConfig.CaptureHoldSeconds)
	ServerHarness.act(h, session, "CaptureFinish", { beastId = beastId })
	expect(h.ctx.Trip.countOf(session)).toBe(1)
end

-- A player with `speed`, or enough of it for an easy way home, who takes a beast of `species` in Meadow.
function GuardSteps.take(
	h: Harness,
	userId: number,
	species: string,
	speed: number?
): (Player, Session)
	local player, session = ServerHarness.enter(h, userId, GuardSteps.MEADOW)
	h.ctx.Treadmill.addSpeed(session, speed or GuardSteps.TRAINED)
	assert(session.profile, "expected a profile").metMom = true
	GuardSteps.capture(h, session, species)
	return player, session
end

-- What the player was told of the guard, in order.
function GuardSteps.told(h: Harness, player: Player): { string }
	local events: { string } = {}
	for _, payload in h.notices[player] or {} do
		-- Reason: the harness's own transport only takes the notices of the services.
		local notice = payload :: { kind: string, event: string? }
		if notice.kind == "guard" and notice.event then
			table.insert(events, notice.event)
		end
	end
	return events
end

function GuardSteps.sleepOf(h: Harness, session: Session): number
	return SleepRules.meterAt(h.ctx.Trip.metersOf(session)[1], h.clock:now())
end

-- Lets time pass, a check at a time, until the guard is in `state` or `most` seconds went by.
function GuardSteps.runUntil(h: Harness, state: string, most: number)
	local left = most
	while
		left > 0
		and not (GuardSteps.guards(h)[1] and GuardSteps.guards(h)[1]:GetAttribute("State") == state)
	do
		ServerHarness.step(h, Config.CheckSeconds)
		left -= Config.CheckSeconds
	end
end

-- She is up and runs, and the player of `session`, far ahead of her, sees the way again: the bumps count.
function GuardSteps.seeAgain(h: Harness, session: Session)
	GuardSteps.runUntil(h, "Run", 5)
	h.ctx.Movement.teleport(session, CFrame.new(0, 3, -150))
	ServerHarness.run(h, Config.BlindSeconds + Config.CheckSeconds)
end

-- The player of `session` keeps far ahead of her until she had her run, and walks out of Meadow.
function GuardSteps.getAway(h: Harness, session: Session)
	GuardSteps.runUntil(h, "Run", 5)
	h.ctx.Movement.teleport(session, CFrame.new(0, 3, -100))
	ServerHarness.run(h, Config.CleanSeconds + 0.3)
	h.ctx.Movement.teleport(session, CFrame.new(0, 3, -50))
	ServerHarness.step(h, Config.CheckSeconds)
end

return GuardSteps
