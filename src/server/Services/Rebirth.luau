--!strict
-- Rebirth: the rebirths of each player (decision D73). The only module that writes
-- `profile.rebirths` and publishes the `rebirths` and `carts` keys. Answers the Rebirth action:
-- in one block without yields it asks each owner for its part (Wallet, Upgrades, Treadmill, Pen),
-- counts the rebirth, fires Rebirthed and saves, so the profile ends as RebirthRules.apply says.
-- The carts are not saved: they follow from the rebirths (D74).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local RebirthRules = require(ReplicatedStorage.Shared.Rules.RebirthRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local Progress = require(ReplicatedStorage.Shared.Types.Progress)
local Result = require(ReplicatedStorage.Shared.Types.Result)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Signal<T...> = Packages.Signal<T...>

local SCOPE = "Rebirth"

local rebirthed: Signal<Session, number> = Signal.new()

local Rebirth = {}

Rebirth.name = "Rebirth"

-- Fires after a rebirth with the number of rebirths the player has now.
Rebirth.Rebirthed = rebirthed

local ctx: ServerContext
local wallTime: () -> number
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()

local function readyProfile(session: Session): Profile.Profile?
	return if session.state == "ready" then session.profile else nil
end

-- Tells the client of a ready `session` its rebirths and the carts they give.
local function publish(session: Session)
	local profile = readyProfile(session)
	if profile then
		ctx.PlayerStateSync.set(session, "rebirths", profile.rebirths)
		ctx.PlayerStateSync.set(session, "carts", RebirthRules.cartsFor(profile.rebirths))
	end
end

-- Why the player of `session` cannot rebirth now, in the order of D73; nil when they can.
local function refusalOf(session: Session, profile: Profile.Profile): Progress.RebirthRefusal?
	if RebirthRules.next(profile.rebirths) == nil then
		return "max_rebirths"
	elseif #ctx.Trip.cargoOf(session) > 0 then
		return "carrying"
	elseif ctx.Treadmill.isTraining(session) then
		return "training"
	end
	local can, refusal = RebirthRules.canRebirth(profile)
	return if can then nil else refusal
end

-- The action Rebirth: refused without a loaded profile and for each reason of refusalOf. Accepted,
-- the whole balance pays for it and each owner resets its part. Answers the rebirths the player
-- has now.
local function rebirth(session: Session, _args: Context.ActionArgs): Context.ActionResult
	local profile = readyProfile(session)
	if profile == nil then
		return Result.fail("not_ready")
	end
	local refusal = refusalOf(session, profile)
	if refusal then
		return Result.fail(refusal)
	end
	-- Pen settles the profile at wallTime too. Nothing below yields, so both reads fall within the
	-- same moment; os.time() can still tick a second between them, which moves `settledAt` of an
	-- empty pen by 1 s and nothing else.
	local expected = RebirthRules.apply(profile, wallTime())
	-- Whatever could throw halfway throws here, before the first write, and changes nothing: the
	-- rate of the pen reads every beast in it, which Pen.resetCoins reads again after the payment.
	-- Wallet.change is the first write, so its throw changes nothing either; the other steps write
	-- values that are valid by construction (levels of a loaded profile or 0, a Speed of 0, keys
	-- that StateKeys declares), and Rebirthed runs its listeners in their own threads.
	ctx.Pen.rateOf(session)
	-- From the payment to the save nothing yields: a second request sees all of it or none.
	local paid = ctx.Wallet.change(session, -ctx.Wallet.balanceOf(session), "rebirth")
	if not paid.ok then
		return paid
	end
	ctx.Upgrades.restore(session, expected.upgrades)
	ctx.Treadmill.resetSpeed(session)
	ctx.Pen.resetCoins(session)
	profile.rebirths = expected.rebirths
	publish(session)
	rebirthed:Fire(session, profile.rebirths)
	if not ctx.Persistence.saveNow(session) then
		Log.count(SCOPE, "save_failed")
	end
	return Result.ok(profile.rebirths)
end

-- Stores dependencies and creates state. Must not yield. Throws without `deps.wallTime`: the pen
-- is settled in Unix time.
function Rebirth.init(context: ServerContext)
	ctx = context
	wallTime = assert(context.deps.wallTime, "Rebirth needs deps.wallTime")
end

-- Publishes the rebirths of every session once it is ready, the ones already ready included, and
-- answers Rebirth.
function Rebirth.start()
	connections:Connect(ctx.PlayerSession.SessionReady, publish)
	for _, session in ctx.PlayerSession.all() do
		publish(session)
	end
	ctx.NetRouter.handle("Rebirth", rebirth)
end

-- The rebirths the profile of `session` holds; 0 while the profile is not loaded.
function Rebirth.rebirthsOf(session: Session): number
	local profile = session.profile
	return if profile then profile.rebirths else 0
end

-- Gives a ready `session` one more rebirth, up to the last of Config.Rebirth, without charging or
-- resetting anything: the shortcut of DevTools for a trial that needs a cart. Publishes, fires
-- Rebirthed (Trip refills the Calm charges on it, as on any rebirth) and asks for a save soon.
function Rebirth.grant(session: Session)
	local profile = readyProfile(session)
	if profile == nil or RebirthRules.next(profile.rebirths) == nil then
		return
	end
	profile.rebirths += 1
	publish(session)
	rebirthed:Fire(session, profile.rebirths)
	ctx.Persistence.saveSoon(session)
end

-- How many carts the rebirths of `session` give (decision D74).
function Rebirth.cartsOf(session: Session): number
	return RebirthRules.cartsFor(Rebirth.rebirthsOf(session))
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.RebirthService = Rebirth

return service
