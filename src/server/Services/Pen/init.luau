--!strict
-- Pen: the pen of each player, the coins its beasts make and the plate that collects them
-- (decisions D62, D63, D66). It is the only module that writes the pen of a profile and the only
-- one that publishes the `pen` key. The coins on each pen are in Ledger; the plate and the
-- profile's checkpoint, in the loop of Plate; the beast that sleeps, in Bed. Publishes PenChanged, BedChanged
-- and Collected.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local DreamRules = require(ReplicatedStorage.Shared.Rules.DreamRules)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local Bed = require(script.Bed)
local Ledger = require(script.Ledger)
local Plate = require(script.Plate)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Result<T> = Result.Result<T>
type Signal<T...> = Packages.Signal<T...>

local SCOPE = "Pen"
local EMPTY: Economy.Uncollected = table.freeze({ value = 0, at = 0, rate = 0 })

local penChanged: Signal<Session> = Signal.new()
local collected: Signal<Session, number> = Signal.new()

local Pen = {}

Pen.name = "Pen"

-- Fires when the beasts of a pen or the coins on it change.
Pen.PenChanged = penChanged
-- Fires when a beast goes into the Dream Bed or out of it, and when a pen loads with one in it.
Pen.BedChanged = Bed.Changed
-- Fires with what a player does with that bed and which of their dreams it is, from 1.
Pen.BedUsed = Bed.Used
-- Fires after a collect that moved coins, with how many.
Pen.Collected = collected

local ctx: ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()

-- The pen of `profile` as Rules/EconomyRules reads it.
local function entriesIn(profile: Profile.Profile): { Economy.PenEntry }
	-- Reason: saved data; ProfileRules.validate (R001-T039) checks each mutation on load.
	return profile.beasts :: any
end

-- What the passes of `session` multiply its pen by; 1 in a server without a shop.
local function factorOf(session: Session): number
	local shop: Context.ShopService? = ctx.Shop
	return if shop then shop.coinsFactor(session) else 1
end

-- The coins per second a pen of `session` that holds `entries` makes.
local function rateOf(session: Session, entries: { Economy.PenEntry }): number
	return EconomyRules.rate(entries, ctx.Upgrades.levelOf(session, "Feeder"), factorOf(session))
end

-- The coins per second the pen of `session` makes with `profile` as it is now.
local function rateFor(session: Session, profile: Profile.Profile): number
	return rateOf(session, entriesIn(profile))
end

-- Tells the client of `session` what its pen holds, a copy of each entry: the one in the bed, with its hour on the
-- clock of the clients.
local function publishPen(session: Session, profile: Profile.Profile)
	local pen: { Economy.PenEntry } = {}
	local bed = Bed.of(session)
	for index, entry in entriesIn(profile) do
		local isAsleep = bed ~= nil and bed.index == index
		table.insert(
			pen,
			if bed and isAsleep then DreamRules.asleep(entry, bed.wakesAt) else table.clone(entry)
		)
	end
	ctx.PlayerStateSync.set(session, "pen", pen)
end

-- Opens the pen of `session` the first time anyone asks for it once the session is ready: adds
-- what it made while the player was away and tells the client everything about it.
local function open(session: Session, profile: Profile.Profile)
	-- What it made alone is paid at what it made then: a beast that wakes up now was not bigger yet.
	local absence = Ledger.open(session, profile, rateFor(session, profile), factorOf(session))
	if Bed.open(session, profile) then
		local rate = rateFor(session, profile)
		local state = EconomyRules.settle(Ledger.stateOf(session), Ledger.now(), rate)
		Ledger.write(session, profile, state)
	end
	local shop: Context.ShopService? = ctx.Shop
	if shop and not shop.passesKnown(session) then
		absence = Ledger.owe(session, absence, factorOf(session))
	end
	Plate.track(session)
	publishPen(session, profile)
	ctx.PlayerStateSync.set(session, "penCapacity", Pen.capacityOf(session))
	ctx.PlayerStateSync.set(session, "absence", absence)
end

-- The profile of `session` while it is ready, with its pen open; nil otherwise. A module that hears
-- of a ready session before Pen does may already ask (decision D47), so any call opens it.
local function profileOf(session: Session): Profile.Profile?
	local profile = session.profile
	if session.state ~= "ready" or profile == nil then
		return nil
	end
	if not Ledger.isOpen(session) then
		open(session, profile)
	end
	return profile
end

-- Puts `entry` where the beast at `index` of the pen of `session` is, and settles the coins on the pen, which makes
-- what it holds from now on. `mark` notes it once nothing can fail.
local function replace(
	session: Session,
	profile: Profile.Profile,
	index: number,
	entry: Economy.PenEntry,
	mark: () -> ()
)
	-- As in Pen.admit: what can throw runs before the pen changes.
	local with = table.clone(entriesIn(profile))
	with[index] = entry
	local state = EconomyRules.settle(Ledger.stateOf(session), Ledger.now(), rateOf(session, with))
	mark()
	entriesIn(profile)[index] = entry
	Ledger.write(session, profile, state)
	penChanged:Fire(session)
	publishPen(session, profile)
end

-- Brings the coins on the pen of `session` up to now at the rate it made until now, and makes it
-- make what `profile` makes from now on.
local function settleProfile(session: Session, profile: Profile.Profile)
	local state =
		EconomyRules.settle(Ledger.stateOf(session), Ledger.now(), rateFor(session, profile))
	Ledger.write(session, profile, state)
	penChanged:Fire(session)
end

-- The passes of `session` changed, or the last one was read: what the pen made until now stays at the
-- old rate, and the absence gets what each pass read late adds to it (D87), which its client hears.
local function bonusChanged(session: Session)
	Pen.settle(session)
	local shop = ctx.Shop
	local owed, absence =
		Ledger.takeOwed(session, shop.absenceFactor(session), shop.passesKnown(session))
	if owed > 0 then
		Pen.credit(session, owed)
	end
	if absence then
		ctx.PlayerStateSync.set(session, "absence", absence)
	end
end

-- A Pen bought makes the pen of `session` bigger: its client hears the new capacity. The beast
-- that waits on the full pen goes in at the next check of the delivery zone.
local function upgraded(session: Session, name: Economy.UpgradeName)
	if name == "Pen" and profileOf(session) then
		ctx.PlayerStateSync.set(session, "penCapacity", Pen.capacityOf(session))
	end
end

-- The player of `session` is leaving: the pair of the profile keeps every coin until now, before
-- the session's trove lets Persistence give the profile back.
local function closing(session: Session)
	Plate.forget(session)
	Bed.forget(session)
	Ledger.close(session, session.profile)
end

-- Stores dependencies and creates state. Must not yield. Throws without `deps.wallTime`.
function Pen.init(context: ServerContext)
	ctx = context
	Ledger.init(context)
	Bed.init(context, { profileOf = profileOf, replace = replace })
	Plate.init(context, { profileOf = profileOf, collect = Pen.collect, check = Bed.check })
end

-- Opens the pen of every session as it gets ready, the ones already ready included, settles it as the
-- player leaves or their passes change, answers SellBeast and DreamBed from anywhere (D66) and starts the
-- plate.
function Pen.start()
	connections:Connect(ctx.PlayerSession.SessionReady, function(session: Session)
		profileOf(session)
	end)
	connections:Connect(ctx.PlayerSession.SessionClosing, closing)
	connections:Connect(ctx.Upgrades.UpgradeBought, upgraded)
	local shop: Context.ShopService? = ctx.Shop
	if shop then
		connections:Connect(shop.BonusChanged, bonusChanged)
	end
	ctx.NetRouter.handle("SellBeast", function(session: Session, args: Context.ActionArgs)
		local expected: Economy.PenEntry =
			{ species = args.species, mutation = args.mutation, size = args.size }
		return Pen.sell(session, args.index, expected)
	end)
	ctx.NetRouter.handle("DreamBed", function(session: Session, args: Context.ActionArgs)
		local expected: Economy.PenEntry =
			{ species = args.species, mutation = args.mutation, size = args.size }
		return if args.on
			then Bed.tuck(session, args.index, expected)
			else Bed.rouse(session, args.index, expected)
	end)
	for _, session in ctx.PlayerSession.all() do
		profileOf(session)
	end
	Plate.start()
end

-- A copy of each beast in the pen of `session`; none while the profile is not loaded.
function Pen.entriesOf(session: Session): { Economy.PenEntry }
	local entries = {}
	local profile = profileOf(session)
	for _, entry in if profile then entriesIn(profile) else {} do
		table.insert(entries, table.clone(entry))
	end
	return entries
end

-- How many beasts there are in the pen of `session`; 0 while the profile is not loaded. Copies none.
function Pen.countOf(session: Session): number
	local profile = profileOf(session)
	return if profile then #profile.beasts else 0
end

-- How many beasts the pen of `session` holds at the level of its Pen upgrade.
function Pen.capacityOf(session: Session): number
	return UpgradeRules.penCapacity(ctx.Upgrades.levelOf(session, "Pen"))
end

-- Puts `entry` in the pen of `session` and settles its coins, so the beast makes coins from now
-- on; false, and no change, while the profile is not loaded or the pen is full. A pen loaded above
-- its capacity keeps every beast and takes no other (decision D64). Throws for a species that
-- Config/Beasts does not have, before the pen changes.
function Pen.admit(session: Session, entry: Economy.PenEntry): boolean
	EconomyRules.beastRate(entry)
	local profile = profileOf(session)
	if profile == nil or #profile.beasts >= Pen.capacityOf(session) then
		return false
	end
	-- Everything that can throw runs before the pen changes: a beast that went in and was refused
	-- would stay in the arms too, and go in again at every check.
	local with: { Economy.PenEntry } = table.clone(entriesIn(profile))
	table.insert(with, entry)
	local state = EconomyRules.settle(Ledger.stateOf(session), Ledger.now(), rateOf(session, with))
	table.insert(
		profile.beasts,
		{ species = entry.species, mutation = entry.mutation, size = entry.size }
	)
	Ledger.write(session, profile, state)
	penChanged:Fire(session)
	publishPen(session, profile)
	return true
end

-- Sells the beast at `index` of the pen of `session` when it is `expected` (same species, mutation
-- and size, decisions D66 and D96), pays SellSeconds of what it makes, settles the coins on the pen
-- and asks for a save. Returns the price; no_such_beast, and no change, when that index holds
-- another beast or none, asleep for the one in the Dream Bed, and not_ready while the profile is not loaded.
function Pen.sell(session: Session, index: number, expected: Economy.PenEntry): Result<number>
	local profile = profileOf(session)
	if profile == nil then
		return Result.fail("not_ready")
	end
	local entry = entriesIn(profile)[index]
	if entry == nil or not EconomyRules.sameEntry(entry, expected) then
		return Result.fail("no_such_beast")
	elseif entry.wakesAt then
		return Result.fail("asleep")
	end
	-- Everything that can throw runs before the payment: a sale pays and changes the pen, or neither.
	local price = EconomyRules.sellValue(entry)
	local left = table.clone(entriesIn(profile))
	table.remove(left, index)
	local state = EconomyRules.settle(Ledger.stateOf(session), Ledger.now(), rateOf(session, left))
	local paid = ctx.Wallet.change(session, price, "sell")
	if not paid.ok then
		return paid
	end
	table.remove(profile.beasts, index)
	Ledger.write(session, profile, state)
	penChanged:Fire(session)
	publishPen(session, profile)
	if not ctx.Persistence.saveSoon(session) then
		Log.count(SCOPE, "save_failed")
	end
	return Result.ok(price)
end

-- Brings the coins on the pen of `session` up to now at the rate it made, and makes it make what
-- its beasts make from now on.
function Pen.settle(session: Session)
	local profile = profileOf(session)
	if profile then
		settleProfile(session, profile)
	end
end

-- The coins on the pen of `session` as a function of time; nothing while the profile is not loaded.
function Pen.uncollectedOf(session: Session): Economy.Uncollected
	return if profileOf(session) then Ledger.stateOf(session) else EMPTY
end

-- The beast in the Dream Bed of `session`, or nil when it is empty.
function Pen.bedOf(session: Session): Economy.Bed?
	return Bed.of(session)
end

-- Coins per second the pen of `session` makes now.
function Pen.rateOf(session: Session): number
	local profile = profileOf(session)
	return if profile then rateFor(session, profile) else 0
end

-- Moves the whole coins on the pen of `session` to its balance, leaves the fraction on the pen and
-- returns how many it moved. With less than one whole coin it does nothing at all (decision D62).
function Pen.collect(session: Session): number
	local profile = profileOf(session)
	if profile == nil then
		return 0
	end
	local now = Ledger.now()
	local settled = EconomyRules.settle(Ledger.stateOf(session), now, rateFor(session, profile))
	local whole, rest = EconomyRules.collect(settled, now)
	if whole < 1 or not ctx.Wallet.change(session, whole, "collect").ok then
		return 0
	end
	Ledger.write(session, profile, rest)
	penChanged:Fire(session)
	collected:Fire(session, whole)
	return whole
end

-- Adds `amount` coins to the coins on the pen of `session` (DevTools, conflict C14). Throws on an
-- amount that is not a positive, finite number.
function Pen.credit(session: Session, amount: number)
	if not (amount > 0 and amount < math.huge) then
		error(`Pen.credit: the amount must be a positive number, got {amount}`, 2)
	end
	local profile = profileOf(session)
	if profile == nil then
		return
	end
	local settled =
		EconomyRules.settle(Ledger.stateOf(session), Ledger.now(), rateFor(session, profile))
	Ledger.write(session, profile, Ledger.make(settled.value + amount, settled.at, settled.rate))
	penChanged:Fire(session)
end

-- Drops the coins on the pen of `session` and settles it now at the rate it makes now, as a rebirth
-- does (decision D73): the profile's pair becomes 0 coins at this Unix time. Does nothing while the
-- profile is not loaded.
function Pen.resetCoins(session: Session)
	local profile = profileOf(session)
	if profile then
		-- Nothing is owed of an absence whose coins go.
		Ledger.takeOwed(session, 0, true)
		Ledger.write(session, profile, Ledger.make(0, Ledger.now(), rateFor(session, profile)))
		penChanged:Fire(session)
	end
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.PenService = Pen

return service
