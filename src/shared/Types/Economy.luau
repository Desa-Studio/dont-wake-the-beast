--!strict
-- Economy: the shared types of the pen, its coins and the upgrades bought with them, and what the
-- services that own them offer their peers.
local Beast = require(script.Parent.Beast)
local Packages = require(script.Parent.Packages)
local Result = require(script.Parent.Result)

type Signal<T...> = Packages.Signal<T...>

-- One beast of a pen, as the profile keeps it and the clients see it.
export type PenEntry = {
	read species: string,
	read mutation: Beast.Mutation?,
	read size: Beast.Size?,
	-- Only for the one in the Dream Bed: when it wakes up, in Unix time in the profile and on the server's
	-- clock for a client (spec 010, P).
	read wakesAt: number?,
}

-- The beast in the Dream Bed of a pen: its place there, when it wakes up, on the clock every client shares,
-- and how long its whole dream is.
export type Bed = {
	read index: number,
	read entry: PenEntry,
	read wakesAt: number,
	read seconds: number,
}

-- Whether the Dream Bed of a player takes a beast now: it does, somebody sleeps there or the team closed it (spec
-- 011, AD).
export type BedState = "ready" | "taken" | "closed"

-- What happens with the Dream Bed: a beast goes in, out before its time, or wakes up with its player there; or
-- the player comes back to one that woke up meanwhile, or to one that still sleeps.
export type BedUse = "Tucked" | "Roused" | "Woke" | "Returned" | "Early"

-- A beast that woke up in the Dream Bed, as it is now, and which dream of its player that was.
export type Woke = {
	read species: string,
	read mutation: Beast.Mutation?,
	read size: Beast.Size?,
	read number: number,
}

-- The coins on a pen as a function of time: `at` is server time (decision D63).
export type Uncollected = { read value: number, read at: number, read rate: number }

-- How long a player was away, in seconds, and the coins their pen made meanwhile: `isMost` when it is all
-- an absence pays, and `isPartial` while not every pass of the player was read, which may add to it.
export type Absence = {
	read coins: number,
	read seconds: number,
	read isMost: boolean,
	read isPartial: boolean?,
}

export type UpgradeName = "Pen" | "Feeder" | "CalmKit" | "SoftGrip" | "Cage" | "Suspension"

-- The level of every upgrade, from 0 to its MaxLevel in Config/Upgrades.
export type UpgradeLevels = {
	Pen: number,
	Feeder: number,
	CalmKit: number,
	SoftGrip: number,
	Cage: number,
	Suspension: number,
}

-- Every reason why the coins change. A new one also needs its row in Rules/AnalyticsMap, or the balances of the
-- dashboard stop adding up: AnalyticsMap.spec goes through all of these.
local COIN_REASONS = {
	collect = true,
	sell = true,
	upgrade = true,
	dev = true,
	rebirth = true,
	drink = true,
	biome = true,
	repair = true,
	purchase = true,
	collection = true,
	goal = true,
	gift = true,
	giant = true,
	close = true,
	peddler = true,
	peddlerDrink = true,
	help = true,
	mother = true,
}
table.freeze(COIN_REASONS)

-- Why the coins changed: what the economy event of Wallet carries.
export type CoinReason = keyof<typeof(COIN_REASONS)>

-- The interfaces below take the session type as `S`: Types/Session needs Types/Profile, which
-- needs this file, so this file cannot name it. Types/Context passes Session.

-- The only module that changes a player's coins.
export type WalletApi<S> = {
	read balanceOf: (session: S) -> number,
	-- Adds `delta` to the balance and returns the new one. Fails, and changes nothing, when the
	-- balance would go below 0 or the session has no profile.
	read change: (session: S, delta: number, reason: CoinReason) -> Result.Result<number>,
	-- Fires after each change with the delta, its reason and the new balance.
	read CoinsChanged: Signal<S, number, CoinReason, number>,
}

-- The levels of the upgrades a player bought with coins and what they give.
export type UpgradesApi<S> = {
	read levelOf: (session: S, name: UpgradeName) -> number,
	-- What the upgrade gives at the player's level, as Rules/UpgradeRules computes it.
	read effect: (session: S, name: UpgradeName) -> number,
	-- Sets every upgrade to the level of `levels`, as a rebirth leaves them (decision D73).
	read restore: (session: S, levels: UpgradeLevels) -> (),
	-- Fires after a purchase with the upgrade and its new level.
	read UpgradeBought: Signal<S, UpgradeName, number>,
}

-- The pen of each player: its beasts, the coins they make and the plate that collects them.
export type PenApi<S> = {
	read entriesOf: (session: S) -> { PenEntry },
	-- How many beasts it holds now, without copying them.
	read countOf: (session: S) -> number,
	read capacityOf: (session: S) -> number,
	-- Puts a beast in the pen; false, and no change, when it is full.
	read admit: (session: S, entry: PenEntry) -> boolean,
	-- Sells the beast at `index` when it is `expected` and returns the coins it paid.
	read sell: (session: S, index: number, expected: PenEntry) -> Result.Result<number>,
	-- Brings the coins on the pen up to now at the current rate.
	read settle: (session: S) -> (),
	read uncollectedOf: (session: S) -> Uncollected,
	-- Coins per second the pen makes now.
	read rateOf: (session: S) -> number,
	-- Moves the whole coins on the pen to the balance and returns how many it moved.
	read collect: (session: S) -> number,
	-- Adds `amount` coins to the coins on the pen.
	read credit: (session: S, amount: number) -> (),
	-- Drops the coins on the pen and settles it at the current rate, as a rebirth does (D73).
	read resetCoins: (session: S) -> (),
	read PenChanged: Signal<S>,
	-- The beast in the Dream Bed, or nil when it is empty (spec 010, P).
	read bedOf: (session: S) -> Bed?,
	-- Fires when a beast goes into the bed or out of it, and when a pen loads with one in it.
	read BedChanged: Signal<S>,
	-- Fires with what a player does with the bed and which of their dreams it is, from 1.
	read BedUsed: Signal<S, BedUse, number>,
	-- Fires after a collect that moved coins, with how many.
	read Collected: Signal<S, number>,
}

-- What the economy HUD and panels read and ask for: the coins, the pen and the upgrades. The
-- requests are fire and forget; a refusal comes back through Refused with its code. ClientContext wraps it.
export type EconomyControlsApi = {
	read coins: () -> number,
	read pen: () -> { PenEntry },
	read penCapacity: () -> number,
	-- The coins on the pen as a function of time, or nil until the server sent them.
	read uncollected: () -> Uncollected?,
	read upgrades: () -> UpgradeLevels,
	-- The beast waiting in the player's arms for room in a full pen, or nil when none waits.
	read fullPen: () -> PenEntry?,
	-- The absence that ended with this session, as the server sent it after the load and again once a pass
	-- read late added to it, or nil until then.
	read absence: () -> Absence?,
	-- The last beast that woke up in the Dream Bed since the player came, or nil (spec 010, P).
	read woke: () -> Woke?,
	-- Whether the Dream Bed takes a beast now; PenChanged fires when that changes.
	read bedState: () -> BedState,
	read sell: (index: number, entry: PenEntry) -> (),
	-- Puts the beast `entry` at `index` of the pen in the Dream Bed or, without `on`, takes it out.
	read dream: (index: number, entry: PenEntry, on: boolean) -> (),
	read resolveFullPen: (index: number, entry: PenEntry) -> (),
	read buy: (name: UpgradeName) -> (),
	-- Whether the server already sent it.
	read isLoaded: (key: "pen" | "upgrades") -> boolean,
	-- Whether a request waits for its answer: "sell", "dream", "resolve" or "buy:<upgrade>". WaitingChanged fires
	-- when one starts and when it ends.
	read isWaiting: (key: string) -> boolean,
	read WaitingChanged: Signal<>,
	read CoinsChanged: Signal<number>,
	read PenChanged: Signal<>,
	-- Fires with the coins per second the pen makes, when they change.
	read RateChanged: Signal<number>,
	-- Fires when the server says again how many coins are on the pen, as after a collect.
	read UncollectedChanged: Signal<>,
	read UpgradesChanged: Signal<>,
	read FullPenChanged: Signal<PenEntry?>,
	read AbsenceChanged: Signal<>,
	read WokeChanged: Signal<>,
	-- Fires with the code of the server's refusal of a sale or a purchase.
	read Refused: Signal<string>,
}

-- Every upgrade, in the order the upgrades panel lists them.
local UpgradeNames: { UpgradeName } =
	{ "Pen", "Feeder", "CalmKit", "SoftGrip", "Cage", "Suspension" }
table.freeze(UpgradeNames)

return { UpgradeNames = UpgradeNames, CoinReasons = COIN_REASONS }
