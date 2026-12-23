--!strict
-- Scene: the server the security specs attack: the whole game, a player whose client was modified
-- and a neighbour with something to lose. A setup says what each one brings and what happens before
-- the request.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

type Harness = ServerHarness.Harness
type Session = Context.Session

export type Args = { [string]: unknown }

export type Scene = {
	read h: Harness,
	read player: Player,
	read session: Session,
	read neighbour: Session,
}

export type Setup = {
	-- What the attacker saved, over the profile of a player who did the tutorial.
	read saved: PenSteps.Saved?,
	-- What Roblox sells or answers, before anybody enters.
	read before: ((h: Harness) -> ())?,
	-- What happens before the request; returns the arguments the request carries.
	read arrange: (scene: Scene) -> Args,
}

-- The height of a character on the ground.
local GROUND = 3

local Scene = {}

Scene.ATTACKER = 8000000001
Scene.NEIGHBOUR = 8000000002

-- The saved profile of the neighbour: a pen with beasts, coins and a cart.
local function neighbourSaved(): PenSteps.Saved
	return { beasts = PenSteps.beasts(3, "meadow_rare"), coins = 1000, rebirths = 2 }
end

-- Both players enter `h` as `setup` says, the neighbour first, each on their own plot.
function Scene.enter(h: Harness, setup: Setup): Scene
	if setup.before then
		setup.before(h)
	end
	local _, neighbour = PenSteps.seeded(h, Scene.NEIGHBOUR, neighbourSaved())
	local player, session = PenSteps.seeded(h, Scene.ATTACKER, setup.saved or {})
	return { h = h, player = player, session = session, neighbour = neighbour }
end

-- An `arrange` for a scene where nothing happens before.
function Scene.none(): Args
	return {}
end

-- The attacker sends `name`, which has to go through: it is part of the setup.
function Scene.must(scene: Scene, name: string, args: Args?)
	local answer = ServerHarness.act(scene.h, scene.session, name, args or {})
	assert(answer.ok, `expected {name} to go through`)
end

-- Puts the attacker at `point`, as the server does when it moves someone.
function Scene.put(scene: Scene, point: WorldLayout.Point)
	CartSteps.teleport(scene.h, scene.session, Vector3.new(point.x, GROUND, point.z))
end

-- Puts the attacker in Meadow, where they capture, far from every plot.
function Scene.toMeadow(scene: Scene)
	CartSteps.teleport(scene.h, scene.session, CartSteps.spotOf(Scene.ATTACKER))
end

-- A sleeping beast of `species` two studs from the attacker, in Meadow. Returns its id.
function Scene.sleeper(scene: Scene, species: string?): string
	Scene.toMeadow(scene)
	local beside = CartSteps.spotOf(Scene.ATTACKER) + Vector3.new(0, 0, 2)
	return scene.h.ctx.Beasts.spawn(species or "meadow_common", beside)
end

-- The plot of the neighbour.
function Scene.neighbourPlot(scene: Scene): WorldLayout.Plot
	return CartSteps.plotOf(scene.h, scene.neighbour)
end

-- The plot of the attacker.
function Scene.ownPlot(scene: Scene): WorldLayout.Plot
	return CartSteps.plotOf(scene.h, scene.session)
end

return Scene
