--!strict
-- Carts: the cart of each player (decision D77). The only module that will write
-- `profile.cartBroken` and publish the `cart` key. A skeleton until R001-T062: nobody has a cart,
-- so the player carries in their arms; the signals are real.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trip = require(ReplicatedStorage.Shared.Config.Trip)
local CartTypes = require(ReplicatedStorage.Shared.Types.Cart)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Signal<T...> = Packages.Signal<T...>

local cartBroke: Signal<Session> = Signal.new()
local cartChanged: Signal<Session> = Signal.new()

local Carts = {}

Carts.name = "Carts"

-- Fires when the cart of a session broke, after its state was changed and published.
Carts.CartBroke = cartBroke
-- Fires after the cart of a session changed: taken out, parked, broken or repaired.
Carts.CartChanged = cartChanged

-- Stores dependencies and creates state. Must not yield. Nothing to store yet.
function Carts.init(_context: ServerContext) end

-- Nothing to start until R001-T062.
function Carts.start() end

-- The cart of `session` as its client sees it; nil without a cart, which is everyone for now.
function Carts.viewOf(_session: Session): CartTypes.CartView?
	return nil
end

-- The slots of the cart while it is out; Config/Trip.ArmSlots otherwise, which is always for now.
function Carts.slotsOf(_session: Session): number
	return Trip.ArmSlots
end

-- Whether the cart of `session` is out, hitched to its player. Never, for now.
function Carts.isOut(_session: Session): boolean
	return false
end

-- What the awake beasts in the cart take from the cage each second, from now on. No cage yet.
function Carts.setCageDamage(_session: Session, _perSecond: number) end

-- Shows on the cart's model whether anything in it is restless or awake. No model yet.
function Carts.setRestless(_session: Session, _restless: boolean, _awake: boolean) end

-- Brings a broken cart back now; false when it is not broken, which is always for now.
function Carts.repair(_session: Session): boolean
	return false
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.CartsService = Carts

return service
