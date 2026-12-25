--!strict
-- HelpSteps: the players of the specs where one calms the beast of another: they stand 6 studs apart, far
-- from every plot.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

type Harness = ServerHarness.Harness
type Session = Context.Session

local SPECIES = "meadow_common"
local MEADOW = Vector3.new(0, 3, -200)

local HelpSteps = {}

HelpSteps.SPACING = 6
-- Who carries, who helps, and two more. The doubles call them Kid1, Kid2, Kid3 and Kid4.
HelpSteps.ANA, HelpSteps.BEN, HelpSteps.CAM, HelpSteps.DAN =
	8000000001, 8000000002, 8000000003, 8000000004

function HelpSteps.spotOf(userId: number): Vector3
	return MEADOW + Vector3.new((userId % 10) * HelpSteps.SPACING, 0, 0)
end

function HelpSteps.enter(h: Harness, userId: number): (Player, Session)
	return ServerHarness.enter(h, userId, HelpSteps.spotOf(userId))
end

-- The player of `session` captures a new Common.
function HelpSteps.carry(h: Harness, session: Session)
	local at = HelpSteps.spotOf(session.userId) + Vector3.new(0, 0, 2)
	local args = { beastId = h.ctx.Beasts.spawn(SPECIES, at) }
	assert(ServerHarness.act(h, session, "CaptureStart", args).ok, "expected a capture")
	h.clock:advance(TripConfig.CaptureHoldSeconds)
	assert(ServerHarness.act(h, session, "CaptureFinish", args).ok, "expected a capture")
end

-- Rams the player of `session` and then lets time go by until their bar holds `value`: with time alone the
-- night would come in the middle of a spec, and hold it.
function HelpSteps.fallTo(h: Harness, session: Session, value: number)
	local function bar(): TripTypes.TripBeast
		return h.ctx.Trip.metersOf(session)[1]
	end
	while SleepRules.meterAt(bar(), h.clock:now()) - TripConfig.Bumps.ram > value do
		h.ctx.Hazards.Bumped:Fire(session, "ram")
	end
	ServerHarness.run(h, (SleepRules.meterAt(bar(), h.clock:now()) - value) / bar().rate)
end

-- The notices of `kind` the client of `player` got.
function HelpSteps.notices(h: Harness, player: Player, kind: string): { any }
	local found = {}
	for _, notice: any in h.notices[player] or {} do
		if notice.kind == kind then
			table.insert(found, notice)
		end
	end
	return found
end

return HelpSteps
