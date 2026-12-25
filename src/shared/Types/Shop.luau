--!strict
-- Shop: the keys of what Robux buys, the state the client reads and what the shop needs of the
-- marketplace and offers its peers (decision D85). Everything is named by key; only
-- Infra/Marketplace knows the ids of Roblox. Every instant is server time.
local Packages = require(script.Parent.Packages)
local Result = require(script.Parent.Result)

type Signal<T...> = Packages.Signal<T...>

export type ProductKey =
	"SpeedX2"
	| "SpeedX4"
	| "SpeedX8"
	| "SpeedX16"
	| "SpeedX32"
	| "SpeedX64"
	| "SpeedX128"
	| "SpeedX256"
	| "CoinsSmall"
	| "CoinsMedium"
	| "CoinsLarge"
	| "CalmRefill"
	| "InstantRepair"
	| "SecondChance"

export type PassKey = "DoubleCoins" | "AutoCollect" | "Vip"

export type CoinPack = "CoinsSmall" | "CoinsMedium" | "CoinsLarge"

-- State key `shop`. `forSale` holds every key a player can buy now, products and passes.
export type ShopView = {
	read step: number,
	read passes: { string },
	read forSale: { string },
	read secondChances: number,
	-- The passes that may be paid and Roblox has not confirmed yet; nil when there is none.
	read pending: { string }?,
	-- The passes for sale whose ownership was not read yet: the player may own them; nil when every
	-- one was.
	read unread: { string }?,
}

-- State key `escape`: the window. Both instants are server time.
export type EscapeView = {
	read endsAt: number,
	read openedAt: number,
	read requested: boolean,
}

-- `waiting`: paid, and not granted until the player has the step before it. `first`: as `rescued`, with the Second
-- Chance the player started with, which nobody paid.
export type Outcome = "granted" | "coins" | "saved" | "rescued" | "first" | "waiting"

-- What the server tells one client about a purchase of its player.
export type PurchaseNotice = {
	read kind: "purchase",
	read key: string,
	read outcome: Outcome,
	read coins: number?,
}

-- `key` is nil for a product id that Config/Shop does not have.
export type Receipt = {
	read purchaseId: string,
	read userId: number,
	read key: ProductKey?,
}

-- What Shop needs of Roblox's marketplace, by key and never by id.
export type Marketplace = {
	read isForSale: (key: string) -> boolean,
	read prompt: (player: Player, key: string) -> (),
	-- Yields and may throw.
	read ownsPass: (player: Player, key: PassKey) -> boolean,
	-- `handler` may yield; true tells Roblox the purchase was granted.
	read onReceipt: (handler: (receipt: Receipt) -> boolean) -> (),
	-- The prompt of a pass closed, or the one of a trial purchase: only that, never a proof of purchase.
	-- That of a product Roblox tells to the client of its player, who sends the action PromptClosed.
	read PromptClosed: Signal<Player, string, boolean>,
}

-- What the shop offers its peers. The session type comes as `S`, as in Types/Economy.
export type ShopApi<S> = {
	-- The steps of the Speed ladder bought; 0 without a profile.
	read speedStep: (session: S) -> number,
	-- One of Config/Treadmill.Ladder, from 1 to 256.
	read speedMultiplier: (session: S) -> number,
	-- 1 without passes.
	read coinsFactor: (session: S) -> number,
	-- As coinsFactor, but only of the passes Roblox said the player came with, for the time away.
	read absenceFactor: (session: S) -> number,
	read hasPass: (session: S, key: PassKey) -> boolean,
	-- Whether every pass of the session was read at least once.
	read passesKnown: (session: S) -> boolean,
	read isForSale: (key: string) -> boolean,
	-- Opens the prompt of `key`; fails with coming_soon or busy.
	read prompt: (session: S, key: string) -> Result.Result<boolean>,
	-- Spends one saved Second Chance; false when there is none. And whether it was the one the player started with.
	read takeSecondChance: (session: S) -> (boolean, boolean),
	-- Saves `count` Second Chances that nobody paid for, such as those of a gift code; the caller asks
	-- for the save. Nothing happens without a profile.
	read addSecondChances: (session: S, count: number) -> (),
	read Purchased: Signal<S, ProductKey>,
	read PromptClosed: Signal<S, string, boolean>,
	-- The step or the passes of the session changed, or passesKnown just became true.
	read BonusChanged: Signal<S>,
}

-- What a client's shop controller reads and asks for; ClientContext wraps it. The requests are
-- fire and forget; a refusal comes back through Refused with its code.
export type ShopControlsApi = {
	read view: () -> ShopView,
	-- Whether the server already sent the shop: until then nothing says Coming soon.
	read isLoaded: () -> boolean,
	-- The escape window that is open, or nil while there is none.
	read escape: () -> EscapeView?,
	read isForSale: (key: string) -> boolean,
	-- The Robux price the player pays, or nil until Roblox answered.
	read priceOf: (key: string) -> number?,
	-- Whether Roblox did not give the price in time; it may still come.
	read isPriceLate: (key: string) -> boolean,
	-- For sale with an empty id: only a trial server.
	read isTest: (key: string) -> boolean,
	-- Whether a request for `key` waits for its answer.
	read isAsking: (key: string) -> boolean,
	-- A product or a pass; Second Chance goes to askSecondChance.
	read buy: (key: string) -> (),
	read askSecondChance: () -> (),
	-- Ends the escape window without one, now.
	read declineSecondChance: () -> (),
	read Changed: Signal<>,
	read EscapeChanged: Signal<EscapeView?>,
	-- Fires with the key whose price arrived, or is late.
	read PriceChanged: Signal<string>,
	-- Fires with the key whose request was sent, or answered.
	read AskingChanged: Signal<string>,
	read Refused: Signal<string>,
}

-- Every product and every pass, in the order the shop panel lists them.
local ProductKeys: { ProductKey } = {
	"SpeedX2",
	"SpeedX4",
	"SpeedX8",
	"SpeedX16",
	"SpeedX32",
	"SpeedX64",
	"SpeedX128",
	"SpeedX256",
	"CoinsSmall",
	"CoinsMedium",
	"CoinsLarge",
	"CalmRefill",
	"InstantRepair",
	"SecondChance",
}
table.freeze(ProductKeys)
local PassKeys: { PassKey } = { "DoubleCoins", "AutoCollect", "Vip" }
table.freeze(PassKeys)

return { ProductKeys = ProductKeys, PassKeys = PassKeys }
