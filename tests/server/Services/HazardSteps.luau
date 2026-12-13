--!strict
-- HazardSteps: the steps the specs of Hazards share: a player who carries a beast, and a walk
-- from one spot to another in one frame of a given length.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local expect = JestGlobals.expect

type Harness = ServerHarness.Harness
type Session = Context.Session

-- The length of a frame at 60 frames a second.
local FRAME_SECONDS = 1 / 60

local HazardSteps = {}

HazardSteps.FRAME_SECONDS = FRAME_SECONDS

-- A player standing at `at` with a beast of `species` in their arms.
function HazardSteps.carry(
	h: Harness,
	userId: number,
	at: Vector3,
	species: string
): (Player, Session)
	local beastId = h.ctx.Beasts.spawn(species, at)
	local player, session = ServerHarness.enter(h, userId, at)
	expect(ServerHarness.act(h, session, "CaptureStart", { beastId = beastId }).ok).toBe(true)
	h.clock:advance(TripConfig.CaptureHoldSeconds)
	expect(ServerHarness.act(h, session, "CaptureFinish", { beastId = beastId }).ok).toBe(true)
	return player, session
end

-- Puts the character of `player` at `from`, runs a frame, puts it at `to` and runs a frame of
-- `seconds` (one sixtieth of a second when nil): the step from `from` to `to` takes that frame.
function HazardSteps.walk(h: Harness, player: Player, from: Vector3, to: Vector3, seconds: number?)
	local frame = seconds or FRAME_SECONDS
	ServerHarness.moveTo(h, player, from)
	ServerHarness.step(h, FRAME_SECONDS)
	ServerHarness.moveTo(h, player, to)
	h.clock:advance(frame)
	h.frame:Fire(frame)
end

return HazardSteps
