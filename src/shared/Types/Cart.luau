--!strict
-- Cart: the cart a player pulls, as the server holds it and the client sees it, and what the
-- service and the controller of the carts offer their peers (decision D77).
local Packages = require(script.Parent.Packages)
local SessionTypes = require(script.Parent.Session)

type Signal<T...> = Packages.Signal<T...>
type Session = SessionTypes.Session

export type CartMode = "parked" | "out" | "broken"

-- The cage of a cart as a function of time, like a sleep bar: `at` is server time (D77).
export type CageState = { read value: number, read at: number, read rate: number }

-- The player's cart as the server tells their client: state key `cart`.
export type CartView = {
	read index: number,
	read slots: number,
	read mode: CartMode,
	read cage: CageState,
	read cageMax: number,
	-- When a broken cart comes back, in server time; nil until its owner reaches their plot.
	read repairAt: number?,
	-- Whether it is parked only while its owner trains: they leave with it.
	read isResting: boolean,
}

export type CartsApi = {
	-- nil without a cart.
	read viewOf: (session: Session) -> CartView?,
	-- The slots of the cart while it is out; Config.Trip.ArmSlots otherwise.
	read slotsOf: (session: Session) -> number,
	read isOut: (session: Session) -> boolean,
	-- What the awake beasts in the cart take from the cage each second, from now on.
	read setCageDamage: (session: Session, perSecond: number) -> (),
	-- Shows on the cart's model whether anything in it is restless and whether anything is awake.
	read setRestless: (session: Session, restless: boolean, awake: boolean) -> (),
	-- Brings a broken cart back now; false when it is not broken (CartRepair, Instant Repair).
	read repair: (session: Session) -> boolean,
	-- As repair, but the cart comes out hitched wherever its owner is (Instant Repair).
	read repairHere: (session: Session) -> boolean,
	-- Leaves the cage of a cart that is out at `value`, up to its maximum, losing what it lost.
	read setCage: (session: Session, value: number) -> (),
	read isBroken: (session: Session) -> boolean,
	read CartBroke: Signal<Session>,
	read CartChanged: Signal<Session>,
}

-- What a client's cart controller reads and asks for; ClientContext wraps it. The requests are
-- fire and forget; a refusal comes back through Refused with its code.
export type CartControlsApi = {
	-- The player's cart as the server last sent it, or nil without one.
	read view: () -> CartView?,
	-- The cage at `now`, server time, or nil without a cart.
	read cageAt: (now: number) -> number?,
	read takeOut: () -> (),
	read park: () -> (),
	read repair: () -> (),
	read Changed: Signal<CartView?>,
	read Refused: Signal<string>,
}

return {}
