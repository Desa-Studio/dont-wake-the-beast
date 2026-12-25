--!strict
-- Help: what a Calm on the beast of another player means to the two of them (spec 009, B): who is helped
-- knows by whom while it lasts, both are told when it is done, and who helped is paid for a restless beast.
-- Once a minute it takes no charge of who helps, and one at the last moment is news for the rest of the server
-- (spec 010, Q).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Help)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local HelpRules = require(ReplicatedStorage.Shared.Rules.HelpRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local Holds = require(script.Parent.Holds)
local Meters = require(script.Parent.Meters)

type Session = Context.Session

local SCOPE = "Trip"

local Help = {}

local ctx: Context.ServerContext
-- The helps each player was paid for of late, by UserId: they last longer than a session, so that coming
-- back does not start them over. No other module writes it.
local paid: { [number]: { HelpRules.Paid } } = {}
-- When each player may next help for no charge, by UserId, on the clock the clients share; the same for them.
local freeAt: { [number]: number } = {}
-- The rescues the server was told of that still keep others from being told.
local told: { HelpRules.Told } = {}

local function tell(session: Session, notice: TripTypes.Notice)
	ctx.deps.net.sendNotice(session.player, notice)
end

-- Forgets the helps that do not count any more at `now`.
local function forgetOld(now: number)
	for userId, helps in paid do
		local recent = HelpRules.recent(helps, now)
		paid[userId] = if #recent > 0 then recent else nil
	end
end

-- Pays `helper` for the beast of `target`, if it is time to, and returns how many coins.
local function pay(helper: Session, target: Session): number
	local now = ctx.deps.clock()
	forgetOld(now)
	local helps = paid[helper.userId] or {}
	if not HelpRules.isPaid(helps, target.userId, now) then
		return 0
	end
	local coins = HelpRules.coins(ctx.Pen.rateOf(helper))
	if not ctx.Wallet.change(helper, coins, "help").ok then
		return 0
	end
	table.insert(helps, { to = target.userId, at = now })
	paid[helper.userId] = helps
	if not ctx.Persistence.saveSoon(helper) then
		Log.count(SCOPE, "save_failed")
	end
	return coins
end

-- Stores the context. Must not yield.
function Help.init(context: Context.ServerContext)
	ctx = context
end

-- Whether the next help of `session` takes no charge.
function Help.isFree(session: Session): boolean
	return Meters.now() >= (freeAt[session.userId] or 0)
end

-- Tells the client of `session` when its next free help is; nothing when it is now.
function Help.publishFree(session: Session)
	local at = if Help.isFree(session) then nil else freeAt[session.userId]
	ctx.PlayerStateSync.set(session, "freeHelp", at)
end

-- Spends the free help of `session`, if it has one now, and returns whether it did.
function Help.takeFree(session: Session): boolean
	if not Help.isFree(session) then
		return false
	end
	local now = Meters.now()
	for userId, at in freeAt do
		freeAt[userId] = if at > now then at else nil
	end
	freeAt[session.userId] = now + Config.FreeSeconds
	Help.publishFree(session)
	return true
end

-- Tells the client of `target` who calms their beast until `endsAt`; nobody without a `helper`.
function Help.show(target: Session, helper: Session?, endsAt: number)
	local view: TripTypes.HelperView? = if helper
		then { name = helper.player.DisplayName, endsAt = endsAt }
		else nil
	ctx.PlayerStateSync.set(target, "helper", view)
end

-- Tells every other player that `helper` saves the beast of `target` that a Calm raises, if it is time to.
local function spread(helper: Session, target: Session)
	local now, species = ctx.deps.clock(), Meters.lowestSpecies(target)
	if species == nil or not HelpRules.isNews(told, helper.userId, target.userId, now) then
		return
	end
	for index = #told, 1, -1 do
		if now - told[index].at >= Config.NewsAgainSeconds then
			table.remove(told, index)
		end
	end
	table.insert(told, { helper = helper.userId, carrier = target.userId, at = now })
	for _, other in ctx.PlayerSession.all() do
		if other.state == "ready" and other ~= helper and other ~= target then
			tell(other, {
				kind = "rescue",
				helper = helper.player.DisplayName,
				carrier = target.player.DisplayName,
				species = species,
			})
		end
	end
end

-- A Calm of `helper` is about to raise the lowest bar of `target`: thanks one, tells the other who it was,
-- and whether it was the last moment (`isLast`), which the others hear of too.
function Help.gave(helper: Session, target: Session, isLast: boolean)
	local coins = if Meters.load(target).restless then pay(helper, target) else 0
	tell(helper, { kind = "thanked", name = target.player.DisplayName, coins = coins })
	tell(target, { kind = "helped", name = helper.player.DisplayName, isLast = isLast })
	if isLast and not Holds.isSafe(target) then
		spread(helper, target)
	end
end

return Help
