--!strict
-- GiantSteps: the steps the specs of Giant share: a giant that wakes up, a player who goes to one of its
-- lights and calms it, and what their client was told.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Giant)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local GiantTypes = require(ReplicatedStorage.Shared.Types.Giant)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

type Harness = ServerHarness.Harness
type Session = Context.Session

-- Long enough for PlayerStateSync to send what changed.
local SEND_SECONDS = 0.2

local GiantSteps = {}

-- Where the light `index` of the giant `name` stands, at the height of a character.
function GiantSteps.light(name: string, index: number): Vector3
	local spot = Config.Places[name].Spots[index]
	return Vector3.new(spot.X, 3, spot.Y)
end

function GiantSteps.put(h: Harness, session: Session, position: Vector3)
	h.ctx.Movement.teleport(session, CFrame.new(position))
end

-- What the client of `session` knows of the giant, once everything was sent.
function GiantSteps.told(h: Harness, session: Session): GiantTypes.GiantView?
	ServerHarness.step(h, 0)
	ServerHarness.step(h, SEND_SECONDS)
	-- Reason: Giant is the only one that writes the key.
	return ServerHarness.lastState(h, session.player, "giant") :: any
end

function GiantSteps.view(h: Harness, session: Session): GiantTypes.GiantView
	return assert(GiantSteps.told(h, session), "expected a giant")
end

-- Wakes `name` up and lets its warning pass.
function GiantSteps.wake(h: Harness, name: string)
	assert(h.ctx.Giant.wakeNow(name), "expected it to wake up")
	ServerHarness.run(h, Config.StirSeconds + 0.2)
end

-- The player of `session` asks to calm it, or to stop.
function GiantSteps.calm(h: Harness, session: Session, on: boolean?): Context.ActionResult
	return ServerHarness.act(h, session, "GiantCalm", { on = on ~= false })
end

-- The player of `session` goes to the light `index` of `name` and calms it from there.
function GiantSteps.help(h: Harness, session: Session, name: string, index: number)
	GiantSteps.put(h, session, GiantSteps.light(name, index))
	assert(GiantSteps.calm(h, session).ok, "expected to calm it")
end

return GiantSteps
