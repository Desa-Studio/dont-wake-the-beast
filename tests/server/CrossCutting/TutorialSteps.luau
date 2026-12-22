--!strict
-- TutorialSteps: the steps the specs of the tutorial share: a new player, what their client was
-- told, and each step done the way a player does it, through the actions of the game.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local TutorialConfig = require(ReplicatedStorage.Shared.Config.Tutorial)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local TutorialTypes = require(ReplicatedStorage.Shared.Types.Tutorial)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

type Harness = ServerHarness.Harness
type Session = Context.Session

-- The height of a character on the ground.
local GROUND = 3
-- Long enough for one check of the tutorial and the message that follows it.
local CHECK_SECONDS = TutorialConfig.CheckSeconds + 0.2

local TutorialSteps = {}

-- A player with `done` steps done, and `fields` over the rest of the profile, enters.
function TutorialSteps.enter(
	h: Harness,
	userId: number,
	done: number,
	fields: PenSteps.Saved?
): (Player, Session)
	local saved: PenSteps.Saved = { tutorialStep = done }
	for field, value in fields or {} do
		saved[field] = value
	end
	return PenSteps.seeded(h, userId, saved)
end

-- Lets one check of the tutorial pass and what it published reach the client.
function TutorialSteps.settle(h: Harness)
	ServerHarness.run(h, CHECK_SECONDS)
end

-- What the client of `player` shows now; nil without a tutorial.
function TutorialSteps.view(h: Harness, player: Player): TutorialTypes.TutorialView?
	-- Reason: Tutorial publishes a TutorialView under this key.
	return ServerHarness.lastState(h, player, "tutorial") :: TutorialTypes.TutorialView?
end

-- The step and the goal the client of `player` shows, as "2 deliver"; "none" without a tutorial.
function TutorialSteps.shown(h: Harness, player: Player): string
	local view = TutorialSteps.view(h, player)
	return if view then `{view.step} {view.goal}` else "none"
end

-- The sleeping beast the client of `player` is pointed at.
function TutorialSteps.target(h: Harness, player: Player): Beast.Record
	local view = assert(TutorialSteps.view(h, player), "expected a tutorial")
	local at = assert(view.at, "expected a place to go")
	for _, beast in h.ctx.Beasts.all() do
		local position = beast.position
		if beast.state == "Sleeping" and position.X == at.x and position.Z == at.z then
			return beast
		end
	end
	error("no beast sleeps where the tutorial points", 2)
end

local function teleport(h: Harness, session: Session, point: WorldLayout.Point)
	h.ctx.Movement.teleport(session, CFrame.new(point.x, GROUND, point.z))
end

-- The player of `session`, next to `beast`, holds until it is in their arms.
function TutorialSteps.capture(h: Harness, session: Session, beast: Beast.Record)
	local args = { beastId = beast.id }
	assert(ServerHarness.act(h, session, "CaptureStart", args).ok, "expected a capture")
	ServerHarness.run(h, TripConfig.CaptureHoldSeconds)
	assert(ServerHarness.act(h, session, "CaptureFinish", args).ok, "expected a capture")
end

-- The player of `session` goes to the beast the tutorial points at and captures it.
function TutorialSteps.capturePointed(h: Harness, player: Player, session: Session): Beast.Record
	local beast = TutorialSteps.target(h, player)
	teleport(h, session, { x = beast.position.X + 2, z = beast.position.Z })
	TutorialSteps.capture(h, session, beast)
	TutorialSteps.settle(h)
	return beast
end

-- The player of `session` takes what they carry to their own delivery zone.
function TutorialSteps.deliver(h: Harness, session: Session)
	CartSteps.home(h, session)
	TutorialSteps.settle(h)
end

-- The player of `session` waits `seconds` for coins and collects them on their own plate.
function TutorialSteps.collect(h: Harness, player: Player, session: Session, seconds: number)
	CartSteps.toPlot(h, session)
	ServerHarness.run(h, seconds)
	PenSteps.onPlate(h, player)
	TutorialSteps.settle(h)
end

-- The player of `session` trains `seconds` on their own treadmill and gets off.
function TutorialSteps.train(h: Harness, session: Session, seconds: number)
	teleport(h, session, CartSteps.plotOf(h, session).treadmill)
	assert(ServerHarness.act(h, session, "TreadmillMount", {}).ok, "expected to get on")
	ServerHarness.run(h, seconds)
	assert(ServerHarness.act(h, session, "TreadmillDismount", {}).ok, "expected to get off")
	TutorialSteps.settle(h)
end

-- The player of `session` buys the first level of the Feeder, the cheapest upgrade.
function TutorialSteps.upgrade(h: Harness, session: Session)
	assert(ServerHarness.act(h, session, "BuyUpgrade", { name = "Feeder" }).ok, "expected to buy")
	TutorialSteps.settle(h)
end

-- The player of `session` walks in a straight line until `reach` studs from `to`, at the speed
-- the server gives their character.
function TutorialSteps.walk(h: Harness, session: Session, to: WorldLayout.Point, reach: number)
	local character = assert(session.player.Character, "expected a character")
	local humanoid = assert(character:FindFirstChildOfClass("Humanoid"), "expected a Humanoid")
	local goal = Vector3.new(to.x, GROUND, to.z)
	local step = 0.2
	while true do
		local from = assert(h.ctx.Movement.positionOf(session), "expected a position")
		local way = goal - Vector3.new(from.X, GROUND, from.Z)
		if way.Magnitude <= reach then
			return
		end
		local studs = math.min(humanoid.WalkSpeed * step, way.Magnitude)
		ServerHarness.moveTo(h, session.player, from + way.Unit * studs)
		ServerHarness.step(h, step)
	end
end

return TutorialSteps
