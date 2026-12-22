--!strict
-- CartSteps: the steps the specs of the carts share: a player with a cart, a beast captured into
-- it, a walk home or away, and the cart and its cage as the client of the owner sees them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local CartRules = require(ReplicatedStorage.Shared.Rules.CartRules)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local CartTypes = require(ReplicatedStorage.Shared.Types.Cart)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

type Harness = ServerHarness.Harness
type Session = Context.Session

-- Where a player goes to capture, far from every plot, in Meadow: each player 20 studs along x.
local MEADOW = Vector3.new(0, 3, -200)
local SPACING = 20
-- The height of a character on the ground.
local GROUND = 3
-- The rebirths that give the first cart (Config/Rebirth, decision D74).
local FIRST_CART_REBIRTHS = 2

local CartSteps = {}

CartSteps.MEADOW = MEADOW

-- Where the player `userId` captures, away from the others.
function CartSteps.spotOf(userId: number): Vector3
	return MEADOW + Vector3.new((userId % 10) * SPACING, 0, 0)
end

-- A player with the first cart (rebirths 2, unless `fields` says otherwise) enters and stands in
-- their own plot. Returns the player and the session.
function CartSteps.enter(h: Harness, userId: number, fields: PenSteps.Saved?): (Player, Session)
	local saved: PenSteps.Saved = { rebirths = FIRST_CART_REBIRTHS }
	for field, value in fields or {} do
		saved[field] = value
	end
	return PenSteps.seeded(h, userId, saved)
end

-- Moves the player of `session` the way the server does on purpose, so the watch of Movement
-- does not put back a player who carries.
function CartSteps.teleport(h: Harness, session: Session, position: Vector3)
	h.ctx.Movement.teleport(session, CFrame.new(position))
end

-- A new sleeping beast of `species` next to the player of `session`, at their capture spot, and
-- the player captures it. Returns its id.
function CartSteps.capture(
	h: Harness,
	session: Session,
	species: string?,
	mutation: Beast.Mutation?
): string
	local spot = CartSteps.spotOf(session.userId)
	CartSteps.teleport(h, session, spot)
	local beside = spot + Vector3.new(0, 0, 2)
	local beastId = h.ctx.Beasts.spawn(species or "meadow_common", beside, mutation)
	local args = { beastId = beastId }
	assert(ServerHarness.act(h, session, "CaptureStart", args).ok, "expected a capture")
	h.clock:advance(TripConfig.CaptureHoldSeconds)
	assert(ServerHarness.act(h, session, "CaptureFinish", args).ok, "expected a capture")
	return beastId
end

-- The plot of the player of `session`.
function CartSteps.plotOf(h: Harness, session: Session): WorldLayout.Plot
	return WorldLayout.plot(assert(h.ctx.World.plotOf(session), "expected a plot"))
end

-- Puts the player of `session` on the spawn of their own plot, out of the delivery zone.
function CartSteps.toPlot(h: Harness, session: Session)
	local spawn = CartSteps.plotOf(h, session).spawn
	CartSteps.teleport(h, session, Vector3.new(spawn.x, GROUND, spawn.z))
end

-- Puts the player of `session` in the centre of their own delivery zone and lets one check pass.
function CartSteps.home(h: Harness, session: Session)
	local center = CartSteps.plotOf(h, session).delivery.center
	CartSteps.teleport(h, session, Vector3.new(center.x, GROUND, center.z))
	ServerHarness.run(h, 0.2)
end

-- The cart of the player of `session` as the server holds it.
function CartSteps.view(h: Harness, session: Session): CartTypes.CartView
	return assert(h.ctx.Carts.viewOf(session), "expected a cart")
end

-- The body of the only cart in the world, in a harness booted with one.
function CartSteps.body(h: Harness): BasePart
	local carts = assert(h.root:FindFirstChild("Carts"), "expected the folder of the carts")
	local cart = assert(carts:FindFirstChildWhichIsA("Model"), "expected a cart")
	return assert(cart.PrimaryPart, "expected its body")
end

-- The cage of the cart of `session` now.
function CartSteps.cage(h: Harness, session: Session): number
	return CartRules.cageAt(CartSteps.view(h, session).cage, h.clock:now())
end

-- The bar of the `index`-th beast `session` carries, now.
function CartSteps.bar(h: Harness, session: Session, index: number): number
	local view = assert(h.ctx.Trip.metersOf(session)[index], "expected a carried beast")
	return SleepRules.meterAt(view, h.clock:now())
end

-- How fast the bar of the `index`-th beast `session` carries falls now.
function CartSteps.rate(h: Harness, session: Session, index: number): number
	return assert(h.ctx.Trip.metersOf(session)[index], "expected a carried beast").rate
end

-- Runs the harness until the bar of the `index`-th beast of `session` reaches 0, and one check
-- more, so the server sees it awake.
function CartSteps.untilAwake(h: Harness, session: Session, index: number)
	local view = assert(h.ctx.Trip.metersOf(session)[index], "expected a carried beast")
	-- A bar that something holds would keep the harness running for ever.
	assert(view.rate > 0, "expected a bar that falls")
	ServerHarness.run(h, SleepRules.meterAt(view, h.clock:now()) / view.rate + 0.2)
end

-- The player of `session` captures a beast at their capture spot, lets it wake up in the cart and
-- waits there until the cage runs out: the cart breaks away from the plot.
function CartSteps.breakCart(h: Harness, session: Session)
	CartSteps.capture(h, session)
	CartSteps.untilAwake(h, session, 1)
	local view = CartSteps.view(h, session)
	ServerHarness.run(h, CartRules.emptyAt(view.cage) - h.clock:now() + 0.2)
	assert(CartSteps.view(h, session).mode == "broken", "expected a broken cart")
end

-- The last cart the client of `player` was told about.
function CartSteps.sent(h: Harness, player: Player): CartTypes.CartView?
	-- Reason: Carts publishes a Types/Cart.CartView under this key.
	return ServerHarness.lastState(h, player, "cart") :: CartTypes.CartView?
end

return CartSteps
