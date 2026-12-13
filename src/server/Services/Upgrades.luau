--!strict
-- Upgrades: the level of each upgrade a player bought with coins and what it gives (decision
-- D65). It is the only module that writes the upgrades of a profile and the only one that
-- publishes the `upgrades` key. Answers BuyUpgrade and publishes each purchase as UpgradeBought.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local Result = require(ReplicatedStorage.Shared.Types.Result)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Signal<T...> = Packages.Signal<T...>

local SCOPE = "Upgrades"

local upgradeBought: Signal<Session, Economy.UpgradeName, number> = Signal.new()

local Upgrades = {}

Upgrades.name = "Upgrades"

-- Fires after a purchase with the upgrade and its new level.
Upgrades.UpgradeBought = upgradeBought

local ctx: ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()

-- Tells the client of a ready `session` the level of every upgrade, a copy of them.
local function publish(session: Session)
	local profile = session.profile
	if session.state == "ready" and profile then
		ctx.PlayerStateSync.set(session, "upgrades", table.clone(profile.upgrades))
	end
end

-- The levels of `profile` by the names of the upgrades.
local function levelsIn(profile: Profile.Profile): { [string]: number }
	-- Reason: UpgradeLevels is a record of the six upgrades; read and written here by their names.
	return profile.upgrades :: any
end

-- The level of upgrade `name` of the player of `session`; 0 while the profile is not loaded.
local function levelOf(session: Session, name: Economy.UpgradeName): number
	local profile = session.profile
	return if profile then levelsIn(profile)[name] else 0
end

-- Whether the player of `session` has a cart, which Cage and Suspension need; none in a spec that
-- boots without Rebirth.
local function hasCart(session: Session): boolean
	local rebirth: Context.RebirthService? = ctx.Rebirth
	return rebirth ~= nil and rebirth.cartsOf(session) > 0
end

-- Buys the next level of upgrade `name` for the player of `session`: charges its price through
-- Wallet, raises the level, settles the pen so the coins made until now count at the old rate,
-- tells the client, fires UpgradeBought and asks for a save. Returns the new level; max_level,
-- needs_cart or no_coins (UpgradeRules.canBuy), and no change, when it cannot be bought.
local function buy(session: Session, name: Economy.UpgradeName): Result.Result<number>
	local profile = session.profile
	if session.state ~= "ready" or profile == nil then
		return Result.fail("not_ready")
	end
	local level = levelOf(session, name)
	local coins = ctx.Wallet.balanceOf(session)
	local can, code = UpgradeRules.canBuy({
		name = name,
		level = level,
		coins = coins,
		hasCart = hasCart(session),
	})
	local price = UpgradeRules.price(name, level)
	if not can or price == nil then
		return Result.fail(code or "max_level")
	end
	-- What could throw throws here, before the first write, and changes nothing: the rate of the
	-- pen reads every beast in it, which Pen.settle reads again after the payment (as Rebirth).
	ctx.Pen.rateOf(session)
	-- From the payment to the save nothing yields: no second request sees the coins gone and the
	-- level not raised yet.
	local paid = ctx.Wallet.change(session, -price, "upgrade")
	if not paid.ok then
		return Result.fail(if paid.code == "insufficient" then "no_coins" else paid.code)
	end
	levelsIn(profile)[name] = level + 1
	ctx.Pen.settle(session)
	publish(session)
	upgradeBought:Fire(session, name, level + 1)
	if not ctx.Persistence.saveSoon(session) then
		Log.count(SCOPE, "save_failed")
	end
	return Result.ok(level + 1)
end

-- Stores dependencies and creates state. Must not yield.
function Upgrades.init(context: ServerContext)
	ctx = context
end

-- Publishes the levels of every session once it is ready, the ones already ready included, and
-- answers BuyUpgrade.
function Upgrades.start()
	connections:Connect(ctx.PlayerSession.SessionReady, publish)
	for _, session in ctx.PlayerSession.all() do
		publish(session)
	end
	ctx.NetRouter.handle("BuyUpgrade", function(session: Session, args: Context.ActionArgs)
		return buy(session, args.name)
	end)
end

-- The level of upgrade `name` of the player of `session`; 0 while the profile is not loaded.
function Upgrades.levelOf(session: Session, name: Economy.UpgradeName): number
	return levelOf(session, name)
end

-- What upgrade `name` gives the player of `session` at their level.
function Upgrades.effect(session: Session, name: Economy.UpgradeName): number
	return UpgradeRules.effect(name, levelOf(session, name))
end

-- Sets every upgrade of `session` to the level of `levels`, as a rebirth leaves them (decision
-- D73), and tells the client. Fires no UpgradeBought: nothing was bought. Does nothing while the
-- profile is not loaded. Throws, before it writes any level, for a level that is not a whole
-- number from 0 to the upgrade's MaxLevel.
function Upgrades.restore(session: Session, levels: Economy.UpgradeLevels)
	-- Reason: UpgradeLevels is a record of the six upgrades; read here by their names.
	local wanted = (levels :: any) :: { [string]: number }
	for _, name in Economy.UpgradeNames do
		-- UpgradeRules throws for a level the upgrade does not have.
		UpgradeRules.effect(name, wanted[name])
	end
	local profile = session.profile
	if session.state ~= "ready" or profile == nil then
		return
	end
	local held = levelsIn(profile)
	for _, name in Economy.UpgradeNames do
		held[name] = wanted[name]
	end
	publish(session)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.UpgradesService = Upgrades

return service
