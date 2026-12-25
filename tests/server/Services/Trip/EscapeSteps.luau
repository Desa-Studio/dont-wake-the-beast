--!strict
-- EscapeSteps: the steps the specs of the escape window share: a beast that wakes up in the arms or
-- empties the cage of a cart, the window as the client sees it, and what a player answers to it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local CartRules = require(ReplicatedStorage.Shared.Rules.CartRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ShopTypes = require(ReplicatedStorage.Shared.Types.Shop)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)

type Harness = ServerHarness.Harness
type Session = Context.Session

-- A step a little longer than the check of Trip (0.2 s), so that it always runs one.
local CYCLE_SECONDS = 0.25

local EscapeSteps = {}

EscapeSteps.RARE = "meadow_rare"
EscapeSteps.COMMON = "meadow_common"
-- Long enough for any bar to fall from full to 0.
EscapeSteps.LONG_SECONDS = 70
-- Long enough for a window nobody answered to close, and the server to have seen it.
EscapeSteps.CLOSED_SECONDS = TripConfig.EscapeWindowSeconds + 0.4

-- Lets one check of Trip pass, and what it published reach the client.
function EscapeSteps.settle(h: Harness)
	ServerHarness.step(h, CYCLE_SECONDS)
	ServerHarness.step(h, 0)
	ServerHarness.step(h, 0)
end

-- The window the client of `player` shows; nil without one.
function EscapeSteps.view(h: Harness, player: Player): ShopTypes.EscapeView?
	-- Reason: Trip publishes a Types/Shop.EscapeView under this key.
	return ServerHarness.lastState(h, player, "escape") :: ShopTypes.EscapeView?
end

-- What the world keeps of `beastId`: Carried, Loose, Gone...
function EscapeSteps.stateOf(h: Harness, beastId: string): string
	return assert(h.ctx.Beasts.get(beastId), "expected the beast").state
end

-- How far `beastId` is from `place`, on the ground.
function EscapeSteps.distance(h: Harness, beastId: string, place: Vector3): number
	local position = assert(h.ctx.Beasts.get(beastId), "expected the beast").position
	return Vector3.new(position.X - place.X, 0, position.Z - place.Z).Magnitude
end

-- The player of `session`, with empty arms, captures a beast of `species` and carries it until its
-- bar is at 0 and the server saw it. Returns its id.
function EscapeSteps.wake(
	h: Harness,
	session: Session,
	species: string,
	mutation: Beast.Mutation?
): string
	local beastId = CartSteps.capture(h, session, species, mutation)
	-- After a delivery the zone holds the bars until a check sees the player out of it.
	EscapeSteps.settle(h)
	CartSteps.untilAwake(h, session, 1)
	EscapeSteps.settle(h)
	return beastId
end

-- The same with a Rare and a Second Chance for sale: the window opens. Returns the beast's id and
-- the window.
function EscapeSteps.open(
	h: Harness,
	player: Player,
	session: Session
): (string, ShopTypes.EscapeView)
	local beastId = EscapeSteps.wake(h, session, EscapeSteps.RARE)
	return beastId, assert(EscapeSteps.view(h, player), "expected an escape window")
end

-- The player of `session` loads a beast of `species` into their cart, it wakes up, and they load a
-- Common beside it, which still sleeps. Returns both ids.
function EscapeSteps.load(h: Harness, session: Session, species: string): (string, string)
	local awake = CartSteps.capture(h, session, species)
	CartSteps.untilAwake(h, session, 1)
	return awake, CartSteps.capture(h, session, EscapeSteps.COMMON)
end

-- Waits until the awake beasts of `session` empty the cage of its cart, and the server saw it.
function EscapeSteps.emptyCage(h: Harness, session: Session)
	local empty = CartRules.emptyAt(CartSteps.view(h, session).cage)
	assert(empty < math.huge, "expected a beast that breaks the cage")
	ServerHarness.run(h, empty - h.clock:now())
	EscapeSteps.settle(h)
end

-- The player of `session` presses Second Chance, a second after whatever they asked for before.
function EscapeSteps.ask(h: Harness, session: Session): Context.ActionResult
	h.clock:advance(1)
	return ServerHarness.act(h, session, "SecondChanceRequest", {})
end

-- Lets time pass until `seconds` after `view` opened.
function EscapeSteps.runTo(h: Harness, view: ShopTypes.EscapeView, seconds: number)
	ServerHarness.run(h, view.openedAt + seconds - h.clock:now())
	ServerHarness.step(h, 0)
end

return EscapeSteps
