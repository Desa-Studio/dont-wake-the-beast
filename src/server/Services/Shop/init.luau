--!strict
-- Shop: what each player bought with Robux: the steps of the Speed ladder, the passes and the
-- Second Chances saved. The only service that talks to the marketplace, through
-- `deps.marketplace`, and the only one that writes `speedStep`, `secondChances` and `purchaseIds`
-- of the profile. The client asks by key and the server opens the prompt of Roblox (decision D85);
-- what was paid arrives as a receipt (Receipts) and gives what Grants says. Publishes `shop`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local ShopRules = require(ReplicatedStorage.Shared.Rules.ShopRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local ShopTypes = require(ReplicatedStorage.Shared.Types.Shop)
local Grants = require(script.Grants)
local Passes = require(script.Passes)
local Prompts = require(script.Prompts)
local Receipts = require(script.Receipts)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Signal<T...> = Packages.Signal<T...>

local SCOPE = "Shop"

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
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()

-- The keys of `keys` that `accepts`, in their order.
local function filter(keys: { string }, accepts: (key: string) -> boolean): { string }
	local kept = {}
	for _, key in keys do
		if accepts(key) then
			table.insert(kept, key)
		end
	end
	return kept
end

-- Every key a player can buy now, products first.
local function keysForSale(): { string }
	-- Reason: `filter` takes plain strings; these lists hold only string literals.
	local products = filter(ShopTypes.ProductKeys :: { string }, Shop.isForSale)
	local passes = filter(ShopTypes.PassKeys :: { string }, Shop.isForSale)
	return table.move(passes, 1, #passes, #products + 1, products)
end

-- The passes `session` has in the state that `is` asks about, in their order.
local function passesThat(
	session: Session,
	is: (session: Session, key: ShopTypes.PassKey) -> boolean
): { string }
	-- Reason: as in `keysForSale`.
	return filter(ShopTypes.PassKeys :: { string }, function(key: string): boolean
		return is(session, key :: ShopTypes.PassKey)
	end)
end

-- Tells the client of a ready `session` what its player bought and what is for sale.
local function publish(session: Session)
	local profile = session.profile
	if session.state ~= "ready" or profile == nil then
		return
	end
	local pending = passesThat(session, Passes.isPending)
	local unread = passesThat(session, Passes.isUnread)
	local view: ShopTypes.ShopView = {
		step = profile.speedStep,
		passes = passesThat(session, Shop.hasPass),
		forSale = keysForSale(),
		secondChances = profile.secondChances,
		pending = if #pending > 0 then pending else nil,
		unread = if #unread > 0 then unread else nil,
	}
	ctx.PlayerStateSync.set(session, "shop", view)
end

-- Why no prompt of `key` can open now, whatever it is; nil when it can.
local function refusalOf(session: Session, key: string): string?
	if not Shop.isForSale(key) then
		return "coming_soon"
	elseif Prompts.isBusy(session, key) then
		return "busy"
	end
	return nil
end

-- The action BuyProduct: opens the prompt of `args.key`, or says why not.
local function buyProduct(session: Session, args: Context.ActionArgs): Context.ActionResult
	local code = refusalOf(session, args.key) or Grants.refusalOf(session, args.key)
	return if code then Result.fail(code) else Shop.prompt(session, args.key)
end

-- The action BuyPass. The player may own already a pass that was not read yet: no prompt until it is.
local function buyPass(session: Session, args: Context.ActionArgs): Context.ActionResult
	local code = refusalOf(session, args.key)
	if code == nil and Shop.hasPass(session, args.key) then
		code = "already_owned"
	elseif code == nil and Passes.isPending(session, args.key) then
		code = "busy"
	elseif code == nil and Passes.isUnread(session, args.key) then
		code = "not_ready"
	end
	return if code then Result.fail(code) else Shop.prompt(session, args.key)
end

-- The prompt of `key` that the player of `session` had closed, which proves nothing: a product bought
-- waits for its receipt and a pass for what Roblox reads. A close of another prompt than the one the shop
-- opened is worth, for a pass, one read.
local function closed(session: Session, key: string, isPurchased: boolean)
	local isPass = table.find(ShopTypes.PassKeys :: { string }, key) ~= nil
	local isPrompted = Prompts.closed(session, key, isPurchased and not isPass)
	if isPurchased and isPass then
		Passes.hinted(session, key, isPrompted)
	end
	if isPrompted then
		promptClosed:Fire(session, key, isPurchased)
	end
end

-- The action PromptClosed: the player of `session` says that their prompt of a product closed.
local function productClosed(session: Session, args: Context.ActionArgs): Context.ActionResult
	closed(session, args.key, args.isPurchased)
	return Result.ok(true)
end

local function track(session: Session)
	Prompts.track(session)
	Receipts.track(session)
	Passes.track(session)
	session.trove:Add(function()
		Passes.forget(session)
		Prompts.forget(session)
		Receipts.forget(session)
	end)
end

-- Stores dependencies. Must not yield.
function Shop.init(context: ServerContext)
	ctx = context
	Prompts.init(context)
	Passes.init(context, {
		changed = function(session: Session)
			publish(session)
			bonusChanged:Fire(session)
		end,
		waitingChanged = publish,
	})
	Grants.init(context, {
		shownOf = Prompts.shownOf,
		bonusChanged = function(session: Session)
			bonusChanged:Fire(session)
		end,
	})
	Receipts.init(context, {
		granted = function(session: Session, key: ShopTypes.ProductKey)
			publish(session)
			purchased:Fire(session, key)
		end,
		processed = Prompts.received,
	})
end

-- Answers BuyProduct, BuyPass and PromptClosed, follows the sessions and the prompts, and takes the
-- receipts: the only place that asks for them.
function Shop.start()
	ctx.NetRouter.handle("BuyProduct", buyProduct)
	ctx.NetRouter.handle("BuyPass", buyPass)
	ctx.NetRouter.handle("PromptClosed", productClosed)
	connections:Add(ctx.PlayerSession.observe(track))
	Passes.start()
	connections:Connect(ctx.PlayerSession.SessionReady, publish)
	for _, session in ctx.PlayerSession.all() do
		publish(session)
	end
	local marketplace = ctx.deps.marketplace
	if marketplace then
		connections:Connect(
			marketplace.PromptClosed,
			function(player: Player, key: string, isPurchased: boolean)
				local session = ctx.PlayerSession.get(player)
				if session then
					closed(session, key, isPurchased)
				end
			end
		)
		marketplace.onReceipt(Receipts.process)
	end
end

-- The steps of the Speed ladder the player of `session` bought; 0 without a profile.
function Shop.speedStep(session: Session): number
	local profile = session.profile
	return if profile then profile.speedStep else 0
end

-- What the ladder multiplies the training of `session` by.
function Shop.speedMultiplier(session: Session): number
	return ShopRules.speedMultiplier(Shop.speedStep(session))
end

-- What the passes of `session` multiply its pen by.
function Shop.coinsFactor(session: Session): number
	return ShopRules.coinsMultiplier(
		Passes.isOwned(session, "DoubleCoins"),
		Passes.isOwned(session, "Vip")
	)
end

-- What they multiply the time the player was away by: only the ones they came with.
function Shop.absenceFactor(session: Session): number
	return ShopRules.coinsMultiplier(
		Passes.cameWith(session, "DoubleCoins"),
		Passes.cameWith(session, "Vip")
	)
end

-- Whether the player of `session` has the pass `key` now, and whether every pass of theirs was
-- read at least once.
Shop.hasPass = Passes.isOwned
Shop.passesKnown = Passes.isKnown

-- Whether a player can buy `key` now.
function Shop.isForSale(key: string): boolean
	local marketplace = ctx.deps.marketplace
	return marketplace ~= nil and marketplace.isForSale(key)
end

-- Opens the prompt of `key` to the player of `session`; fails with coming_soon or busy.
function Shop.prompt(session: Session, key: string): Result.Result<boolean>
	local code = refusalOf(session, key)
	local marketplace = ctx.deps.marketplace
	if code or marketplace == nil then
		return Result.fail(code or "coming_soon")
	end
	-- Both can throw, and then no prompt opened.
	local shown = Grants.packWorth(session, key)
	marketplace.prompt(session.player, key)
	Prompts.opened(session, key, shown)
	return Result.ok(true)
end

-- Spends one Second Chance saved by the player of `session`; false when there is none. And whether it was the one
-- they started with, which goes first.
function Shop.takeSecondChance(session: Session): (boolean, boolean)
	local profile = session.profile
	if session.state ~= "ready" or profile == nil or profile.secondChances < 1 then
		return false, false
	end
	local isFirst = profile.freeChance == true
	profile.secondChances -= 1
	profile.freeChance = nil
	publish(session)
	if not ctx.Persistence.saveSoon(session) then
		Log.count(SCOPE, "save_failed")
	end
	return true, isFirst
end

-- Saves `count` Second Chances for the player of `session`, a present of the game, and tells their
-- client. It asks for no save: whoever gives them saves what they are given for too.
function Shop.addSecondChances(session: Session, count: number)
	local profile = session.profile
	if session.state == "ready" and profile and count > 0 then
		profile.secondChances += count
		publish(session)
	end
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.ShopService = Shop

return service
