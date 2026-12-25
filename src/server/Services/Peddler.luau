--!strict
-- Peddler: what the night peddler sells each player and the purchases (spec 009, K). When he comes and what he
-- brings follow from the clock of the night (Rules/PeddlerRules); this service works out the prices of each
-- player as he comes, which stay for the whole visit, publishes the key `peddler` and answers BuyFromPeddler. Owns
-- `profile.peddler`: what was bought in a visit is not sold again in it, whatever the server. The team may have him
-- not come with the game running (Switches).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local PeddlerRules = require(ReplicatedStorage.Shared.Rules.PeddlerRules)
local ShopRules = require(ReplicatedStorage.Shared.Rules.ShopRules)
local TreadmillRules = require(ReplicatedStorage.Shared.Rules.TreadmillRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local PeddlerTypes = require(ReplicatedStorage.Shared.Types.Peddler)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local Result = require(ReplicatedStorage.Shared.Types.Result)

type Session = Context.Session
type Offer = PeddlerTypes.Offer
type StockView = PeddlerTypes.StockView

local SCOPE = "Peddler"
local KEY = "peddler"

local bought: Packages.Signal<Session, Offer> = Signal.new()

local Peddler = {}

Peddler.name = SCOPE

-- Fires with what a player has just bought from him.
Peddler.Bought = bought

local ctx: Context.ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
-- What each player finds in the visit there is.
local stocks: { [Session]: StockView } = {}
-- Whether he comes, as of the last time the switches were looked at.
local isOn = true

local function show(session: Session, stock: StockView?)
	stocks[session] = stock
	ctx.PlayerStateSync.set(session, KEY, stock)
end

-- What he brings the player of `session`, who has `profile`, and its prices depend on.
local function buyerOf(session: Session, profile: Profile.Profile): PeddlerRules.Buyer
	local biomes, level = ctx.Biomes.ownedOf(session), ctx.Treadmill.levelOf(session)
	local ladder = ShopRules.speedMultiplier(ctx.Shop.speedStep(session))
	return {
		biome = biomes[#biomes],
		penRate = ctx.Pen.rateOf(session),
		treadmill = level,
		speedPerSecond = TreadmillRules.gainPerSecond(level, ladder, false, false),
		collection = profile.collection,
	}
end

-- Fills the shelves for `session` if he is here or on his way, and empties them otherwise.
local function stock(session: Session)
	local profile, moment = session.profile, PeddlerRules.at(ctx.Night.now())
	if session.state ~= "ready" or profile == nil then
		return
	elseif moment.phase == "Away" or not isOn then
		if stocks[session] then
			show(session, nil)
		end
		return
	end
	local offers = PeddlerRules.offers(moment.visit, buyerOf(session, profile), profile.peddler)
	local isNew = profile.peddler.visit == 0
	show(session, table.freeze({ visit = moment.visit, offers = offers, isNew = isNew }))
end

local function stockAll()
	for _, session in ctx.PlayerSession.all() do
		stock(session)
	end
end

-- Has him come or go when the team switched him on or off, and nothing for any other switch: the prices of a visit
-- stay.
local function look()
	local was = isOn
	isOn = ctx.Switches.values().sam
	if isOn ~= was then
		stockAll()
	end
end

-- Why `offer` cannot be given to the player of `session`, but for the coins, or nil.
local function refusalOf(session: Session, offer: Offer): string?
	if offer.isSold then
		return "sold_out"
	elseif offer.goods == "Beast" and ctx.Pen.countOf(session) >= ctx.Pen.capacityOf(session) then
		return "pen_full"
	end
	return nil
end

-- Gives the player of `session` what `offer` says.
local function give(session: Session, offer: Offer)
	if offer.goods == "Drink" then
		ctx.Treadmill.giveDrink(session)
	elseif offer.goods == "Speed" then
		ctx.Treadmill.addSpeed(session, offer.amount or 0)
	elseif offer.goods == "Chance" then
		ctx.Shop.addSecondChances(session, 1)
	else
		local entry: Economy.PenEntry =
			{ species = offer.species or "", mutation = offer.mutation, size = offer.size }
		if ctx.Pen.admit(session, entry) then
			ctx.Collection.add(session, entry)
		else
			Log.count(SCOPE, "not_admitted")
		end
	end
end

-- Whether he sells now what `visit` says to the player of `session`, by where they stand. Returns why not.
local function closedTo(session: Session, stocked: StockView?, visit: number): string?
	local moment = PeddlerRules.at(ctx.Night.now())
	if stocked == nil or moment.phase ~= "Open" then
		return "peddler_gone"
	elseif stocked.visit ~= visit or moment.visit ~= visit then
		return "peddler_gone"
	end
	local at = ctx.Movement.positionOf(session)
	if at == nil or not PeddlerRules.canReach({ x = at.X, z = at.Z }) then
		return "too_far"
	end
	return nil
end

-- The action BuyFromPeddler: charges what is on the shelf `args.shelf`, takes it off and gives it. Nothing in
-- between yields: no second request finds it paid and still on the shelf.
local function buy(session: Session, args: Context.ActionArgs): Result.Result<boolean>
	local profile, stocked = session.profile, stocks[session]
	if session.state ~= "ready" or profile == nil then
		return Result.fail("not_ready")
	end
	local closed = closedTo(session, stocked, args.visit)
	local offer = if stocked then stocked.offers[args.shelf] else nil
	if closed or stocked == nil or offer == nil then
		return Result.fail(closed or "sold_out")
	end
	local refusal = refusalOf(session, offer)
	if refusal then
		return Result.fail(refusal)
	end
	-- The goal of a first Energy Drink is done with his too: the reason tells it.
	local reason: Economy.CoinReason = if offer.goods == "Drink" then "peddlerDrink" else "peddler"
	local paid = ctx.Wallet.change(session, -offer.price, reason)
	if not paid.ok then
		return Result.fail(if paid.code == "insufficient" then "no_coins" else paid.code)
	end
	local shelves = if profile.peddler.visit == stocked.visit
		then table.clone(profile.peddler.shelves)
		else {}
	table.insert(shelves, args.shelf)
	profile.peddler = { visit = stocked.visit, shelves = shelves }
	local offers = table.clone(stocked.offers)
	offers[args.shelf] = PeddlerRules.sold(offer)
	show(session, table.freeze({ visit = stocked.visit, offers = table.freeze(offers) }))
	give(session, offer)
	bought:Fire(session, offer)
	if not ctx.Persistence.saveSoon(session) then
		Log.count(SCOPE, "save_failed")
	end
	return Result.ok(true)
end

-- Stores dependencies. Must not yield.
function Peddler.init(context: Context.ServerContext)
	ctx = context
end

-- Fills or empties the shelves of everybody with each night, and those of who gets ready, and answers
-- BuyFromPeddler.
function Peddler.start()
	-- A spec may boot him without the switches.
	local switches: Context.SwitchesService? = ctx.Switches
	if switches then
		connections:Connect(switches.Changed, look)
		look()
	end
	connections:Connect(ctx.Night.Fell, stockAll)
	connections:Connect(ctx.PlayerSession.SessionReady, stock)
	connections:Connect(ctx.PlayerSession.SessionClosing, function(session: Session)
		stocks[session] = nil
	end)
	stockAll()
	ctx.NetRouter.handle("BuyFromPeddler", buy)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.PeddlerService = Peddler

return service
