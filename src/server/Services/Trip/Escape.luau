--!strict
-- Escape: what keeps a cargo that is about to get away (decisions D89 and D90). A valuable one waits
-- in the escape window while its player can buy a Second Chance; one saved before is spent at once;
-- and neither what one saved nor what the tutorial protects wakes up again (D114). The only module
-- that publishes the `escape` key.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Trip)
local EscapeRules = require(ReplicatedStorage.Shared.Rules.EscapeRules)
local TutorialRules = require(ReplicatedStorage.Shared.Rules.TutorialRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local ShopTypes = require(ReplicatedStorage.Shared.Types.Shop)
local Cage = require(script.Parent.Cage)
local Holds = require(script.Parent.Holds)
local Meters = require(script.Parent.Meters)

type Session = Context.Session

-- What Trip does when a window opens over the cargo of a session: every Calm on it ends.
export type Hooks = { read opened: (session: Session) -> () }

-- What one trip has; `isLost`: its window closed without a purchase. `place`: where the player was
-- when the window opened, until the cargo is saved.
type Trip = { window: ShopTypes.EscapeView?, isUsed: boolean, isLost: boolean, place: Vector3? }

local KEY: ShopTypes.ProductKey = "SecondChance"
-- What a player hears when one they had saved was spent, and when it was the one they started with; the shop tells
-- of the ones just bought.
local RESCUED: ShopTypes.PurchaseNotice =
	table.freeze({ kind = "purchase" :: "purchase", key = KEY, outcome = "rescued" :: "rescued" })
local FIRST: ShopTypes.PurchaseNotice =
	table.freeze({ kind = "purchase" :: "purchase", key = KEY, outcome = "first" :: "first" })

local Escape = {}

local ctx: Context.ServerContext
local hooks: Hooks
-- The trips that have something to remember. No other module writes it.
local trips: { [Session]: Trip } = {}

-- What is kept of the trip of `session`.
local function tripOf(session: Session): Trip
	local known = trips[session]
	if known then
		return known
	end
	local trip: Trip = { window = nil, isUsed = false, isLost = false, place = nil }
	trips[session] = trip
	return trip
end

-- Sets the window of `session` and tells its client; nil closes it and lets the bars fall.
local function setWindow(session: Session, trip: Trip, window: ShopTypes.EscapeView?)
	trip.window = window
	Holds.hold(session, "escape", window ~= nil)
	ctx.PlayerStateSync.set(session, "escape", window)
end

-- Closes the window of `session` without a purchase: the next check lets the cargo go.
local function lose(session: Session, trip: Trip)
	trip.isLost = true
	setWindow(session, trip, nil)
end

-- Puts the cargo of `session` back to sleep, for as long as it is carried: the Second Chance of this
-- trip. A cart repaired since the window opened keeps its cage.
local function save(session: Session, trip: Trip)
	trip.isUsed, trip.place = true, nil
	Meters.raiseTo(session, Config.SecondChanceSleep)
	Meters.keep(session, Config.ProtectedSleep)
	if Cage.spent(session) then
		Cage.leaveAt(session, Config.SecondChanceCage)
	end
	if trip.window then
		setWindow(session, trip, nil)
	end
end

-- Spends one Second Chance the player of `session` had saved on its cargo, and tells them; false
-- when there is none.
local function spendSaved(session: Session, trip: Trip): boolean
	local isSpent, isFirst = ctx.Shop.takeSecondChance(session)
	if not isSpent then
		return false
	end
	save(session, trip)
	ctx.deps.net.sendNotice(session.player, if isFirst then FIRST else RESCUED)
	return true
end

-- Whether a Second Chance may save what `session` carries: valuable, the first of the trip, and of
-- a player who finished the tutorial (decision D109: there none is sold nor spent). Nor is one on the way home with a
-- beast the tutorial laid for them, which comes again by itself.
local function isWorthy(session: Session, trip: Trip): boolean
	local profile = session.profile
	if trip.isLost or profile == nil or profile.tutorialStep < TutorialRules.STEPS then
		return false
	end
	local cargo: EscapeRules.Cargo = {}
	for _, beastId in Meters.ids(session) do
		local beast = ctx.Beasts.get(beastId)
		if beast and beast.state == "Carried" then
			if beast.laidFor == session.userId then
				return false
			end
			table.insert(cargo, { species = beast.species, mutation = beast.mutation })
		end
	end
	return EscapeRules.opensWindow(cargo, trip.isUsed)
end

-- Opens the window of `session`, now.
local function open(session: Session, trip: Trip)
	-- Before the bars stop: a Calm that ends unpaid takes what it held back (decision D59).
	hooks.opened(session)
	Cage.leaveAt(session, 0)
	trip.place = ctx.Movement.positionOf(session)
	local now = Meters.now()
	local endsAt = now + Config.EscapeWindowSeconds
	setWindow(session, trip, { openedAt = now, endsAt = endsAt, requested = false })
end

-- Stores the context and what Trip does when a window opens. Must not yield.
function Escape.init(context: Context.ServerContext, tripHooks: Hooks)
	ctx = context
	hooks = tripHooks
end

-- A bar in the arms of `session`, or the cage of its cart, is at 0. True when the cargo stays for
-- now: saved by a Second Chance the player had, or waiting in the window.
function Escape.onEmpty(session: Session): boolean
	local trip = tripOf(session)
	if trip.window then
		return true
	end
	local shop: Context.ShopService? = ctx.Shop
	if shop == nil or not isWorthy(session, trip) then
		return false
	elseif spendSaved(session, trip) then
		return true
	elseif shop.isForSale(KEY) then
		open(session, trip)
		return true
	end
	return false
end

-- Whether the escape window of `session` is open: nothing else may happen to its cargo.
function Escape.isOpen(session: Session): boolean
	local trip = trips[session]
	return trip ~= nil and trip.window ~= nil
end

-- Whether what `session` carries gets away from the arms: no cart is out, or the one that is was
-- repaired since the window of this cargo opened, and is no way to keep it without paying.
function Escape.isInArms(session: Session): boolean
	local trip = trips[session]
	local isAtStake = trip ~= nil and (trip.window ~= nil or trip.isLost)
	return not Cage.isOut(session) or (isAtStake and not Cage.spent(session))
end

-- Where the cargo of `session` is let go if nobody saves it: where its window opened, so that friends
-- do not carry it home in turns. nil, where the player is, for a cargo without a window.
function Escape.placeOf(session: Session): Vector3?
	local trip = trips[session]
	return if trip then trip.place else nil
end

-- Each check of Trip, before it reads the bars: ends a trip left without cargo, and a window whose
-- time is over or whose player got a Second Chance since it opened (a friend, a code). If they also
-- pay for one, its receipt saves it for later.
function Escape.check(session: Session)
	local trip = trips[session]
	if trip == nil then
		return
	elseif Meters.count(session) == 0 then
		Escape.ended(session)
		return
	end
	local window = trip.window
	if window and not spendSaved(session, trip) and Meters.now() >= window.endsAt then
		lose(session, trip)
	end
end

-- Puts the cargo of `session` back to sleep if its window is open; false when it is not. Runs
-- inside a grant of the shop: it neither yields nor saves.
function Escape.rescue(session: Session): boolean
	local trip = trips[session]
	local isOpen = trip ~= nil and trip.window ~= nil
	if trip and isOpen then
		save(session, trip)
	end
	return isOpen
end

-- The action SecondChanceRequest: opens the prompt of Roblox, and only then gives the player until
-- EscapeWindowMaxSeconds after the window opened.
function Escape.request(session: Session, _args: Context.ActionArgs): Context.ActionResult
	local trip = trips[session]
	local window = if trip then trip.window else nil
	if trip == nil or window == nil then
		return Result.fail("no_window")
	end
	local prompted = ctx.Shop.prompt(session, KEY)
	if prompted.ok then
		local openedAt = window.openedAt
		local endsAt = openedAt + Config.EscapeWindowMaxSeconds
		setWindow(session, trip, { openedAt = openedAt, endsAt = endsAt, requested = true })
	end
	return prompted
end

-- The action SecondChanceDecline: the player does not want one, so nobody waits for the time to pass. Not once they
-- asked: what they may be paying ends with its prompt.
function Escape.decline(session: Session, _args: Context.ActionArgs): Context.ActionResult
	local trip = trips[session]
	local window = if trip then trip.window else nil
	if trip == nil or window == nil then
		return Result.fail("no_window")
	elseif window.requested then
		return Result.fail("busy")
	end
	-- One may have come since the last check.
	if not spendSaved(session, trip) then
		lose(session, trip)
	end
	return Result.ok(true)
end

-- The prompt of `key` closed: without buying, it ends the window that asked for it. After a purchase
-- the receipt is still to come, or came already and there is no window.
function Escape.promptClosed(session: Session, key: string, isPurchased: boolean)
	local trip = trips[session]
	if trip and trip.window and trip.window.requested and key == KEY and not isPurchased then
		-- One may have come since the last check.
		if not spendSaved(session, trip) then
			lose(session, trip)
		end
	end
end

-- Protects `beastId`, which `session` carries, until it leaves the arms, and nothing else that rides with
-- it: while one is protected, no other is. nil ends the protection.
function Escape.protect(session: Session, beastId: string?)
	if beastId then
		Meters.keepOne(session, beastId, Config.ProtectedSleep)
	else
		Meters.keep(session, nil)
	end
end

-- The trip of `session` ended, however it did. Holds keeps its causes by session and not by trip:
-- one left behind would hold the bar of the next beast.
function Escape.ended(session: Session)
	local trip = trips[session]
	if trip == nil then
		return
	end
	trips[session] = nil
	if trip.window then
		setWindow(session, trip, nil)
	end
end

return Escape
