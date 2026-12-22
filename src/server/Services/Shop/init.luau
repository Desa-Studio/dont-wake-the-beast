--!strict
-- Shop: what each player bought with Robux: the steps of the Speed ladder, the passes and the
-- Second Chances saved. The only service that talks to the marketplace, through
-- `deps.marketplace`, and the only one that writes `speedStep`, `secondChances` and `purchaseIds`
-- of the profile. A skeleton until R001-T076: it sells nothing and every factor is 1.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local ShopTypes = require(ReplicatedStorage.Shared.Types.Shop)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Signal<T...> = Packages.Signal<T...>

local purchased: Signal<Session, ShopTypes.ProductKey> = Signal.new()
local promptClosed: Signal<Session, string, boolean> = Signal.new()
local bonusChanged: Signal<Session> = Signal.new()

local Shop = {}

Shop.name = "Shop"

-- Fires after a product was granted, with its key.
Shop.Purchased = purchased
-- Fires when the prompt of a key closed, with whether Roblox says it was bought: never a proof.
Shop.PromptClosed = promptClosed
-- Fires when the step or the passes of the session changed, or passesKnown just became true.
Shop.BonusChanged = bonusChanged

local ctx: ServerContext

-- Stores dependencies. Must not yield.
function Shop.init(context: ServerContext)
	ctx = context
end

function Shop.start() end

-- The steps of the Speed ladder the player of `session` bought; 0 without a profile.
function Shop.speedStep(session: Session): number
	local profile = session.profile
	return if profile then profile.speedStep else 0
end

-- What the ladder multiplies the training of `session` by.
function Shop.speedMultiplier(_session: Session): number
	return 1
end

-- What the passes of `session` multiply its pen by.
function Shop.coinsFactor(_session: Session): number
	return 1
end

-- Whether the player of `session` has the pass `key` now.
function Shop.hasPass(_session: Session, _key: ShopTypes.PassKey): boolean
	return false
end

-- Whether every pass of `session` was read at least once.
function Shop.passesKnown(_session: Session): boolean
	return true
end

-- Whether a player can buy `key` now.
function Shop.isForSale(key: string): boolean
	local marketplace = ctx.deps.marketplace
	return marketplace ~= nil and marketplace.isForSale(key)
end

-- Opens the prompt of `key` to the player of `session`; fails with coming_soon or busy.
function Shop.prompt(_session: Session, _key: string): Result.Result<boolean>
	return Result.fail("coming_soon")
end

-- Spends one Second Chance saved by the player of `session`; false when there is none.
function Shop.takeSecondChance(_session: Session): boolean
	return false
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.ShopService = Shop

return service
