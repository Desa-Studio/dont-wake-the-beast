--!strict
-- Grants: what each product gives (table of R001-T076; decisions D86, D88, D105 and
-- D139). `give` never
-- yields and checks everything before its first write, so a grant that throws or answers nil
-- changed nothing. It asks for no save: the receipt that called it notes its id in the same block
-- and saves both together.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Shop)
local ShopRules = require(ReplicatedStorage.Shared.Rules.ShopRules)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local ShopTypes = require(ReplicatedStorage.Shared.Types.Shop)

type Session = Context.Session
type Outcome = ShopTypes.Outcome
type Profile = Profile.Profile

-- What the shop gives the grants: the coins a pack showed when its prompt opened, and what to do
-- when the Speed step of a session changed.
export type Hooks = {
	read shownOf: (session: Session, key: string) -> number,
	read bonusChanged: (session: Session) -> (),
}

local Grants = {}

local ctx: Context.ServerContext
local hooks: Hooks

-- Stores the context and what the shop gives the grants. Must not yield.
function Grants.init(context: Context.ServerContext, shopHooks: Hooks)
	ctx = context
	hooks = shopHooks
end

-- Why the product `key` would be of no use to the player of `session` now, by the code of the refusal;
-- nil when it would.
function Grants.refusalOf(session: Session, key: string): string?
	local step = ShopRules.stepOf(key)
	if step then
		local current = ctx.Shop.speedStep(session)
		if step <= current then
			return "already_owned"
		end
		return if ShopRules.canBuyStep(current, step) then nil else "needs_previous"
	elseif key == "InstantRepair" then
		return if ctx.Carts.isBroken(session) then nil else "cart_fine"
	elseif key == "CalmRefill" then
		local most = UpgradeRules.calmCharges(ctx.Upgrades.levelOf(session, "CalmKit"))
		return if ctx.Trip.calmChargesOf(session) < most then nil else "calm_full"
	end
	return nil
end

-- What the pack `key` pays the player of `session` now; nil for a product that is not a pack.
function Grants.packWorth(session: Session, key: string): number?
	local profile = session.profile
	if profile == nil or Config.Packs[key] == nil then
		return nil
	end
	-- Reason: ValidateShop checks that every row of Packs is a CoinPack.
	local pack = key :: ShopTypes.CoinPack
	return ShopRules.packCoins(pack, ctx.Pen.rateOf(session), profile.rebirths)
end

-- Pays `coins` and answers `outcome` with them, or nil when the wallet refused.
local function pay(session: Session, coins: number, outcome: Outcome): (Outcome?, number?)
	if not ctx.Wallet.change(session, coins, "purchase").ok then
		return nil, nil
	end
	return outcome, coins
end

-- The coins of a product that has nothing to do.
local function payUnused(session: Session, profile: Profile): (Outcome?, number?)
	local coins = ShopRules.unusedCoins(ctx.Pen.rateOf(session), profile.rebirths)
	return pay(session, coins, "coins")
end

-- Step `step` of the Speed ladder: nil while the one before it is missing (E17), and coins for a step
-- the player already has: never those of a pack that costs more than the step.
local function giveStep(session: Session, profile: Profile, step: number): (Outcome?, number?)
	if step <= profile.speedStep then
		local pack = ShopRules.packForOwnedStep(step)
		if pack == nil then
			return payUnused(session, profile)
		end
		local coins = ShopRules.packCoins(pack, ctx.Pen.rateOf(session), profile.rebirths)
		return pay(session, coins, "coins")
	elseif not ShopRules.canBuyStep(profile.speedStep, step) then
		return nil, nil
	end
	profile.speedStep = step
	hooks.bonusChanged(session)
	return "granted", nil
end

-- Gives the player of `session` what `key` sells. Returns what became of it and the coins it paid,
-- if any; nil, and no change, when it cannot be given now.
function Grants.give(session: Session, key: ShopTypes.ProductKey): (Outcome?, number?)
	local profile = session.profile
	if session.state ~= "ready" or profile == nil then
		return nil, nil
	end
	local step = ShopRules.stepOf(key)
	if step then
		return giveStep(session, profile, step)
	end
	local worth = Grants.packWorth(session, key)
	if worth then
		return pay(session, math.max(worth, hooks.shownOf(session, key)), "granted")
	elseif key == "SecondChance" then
		if ctx.Trip.rescue(session) then
			return "rescued", nil
		end
		profile.secondChances += 1
		return "saved", nil
	end
	local isDone = if key == "CalmRefill"
		then ctx.Trip.refillCalm(session)
		else ctx.Carts.repairHere(session)
	if isDone then
		return "granted", nil
	end
	return payUnused(session, profile)
end

return Grants
