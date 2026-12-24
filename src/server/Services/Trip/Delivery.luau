--!strict
-- Delivery: the delivery zone of each player's own plot. Standing in it holds the bars of the
-- cargo and refills the Calm charges; what the player carries goes into their pen there, through
-- Pen.admit, as far as the pen has room. A beast that does not fit waits in the arms until the
-- player sells it or a beast of the pen for it (ResolveFullPen, decision D66).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Failure = require(ReplicatedStorage.Shared.Infra.Failure)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local BeastFsm = require(ReplicatedStorage.Shared.Rules.BeastFsm)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local Calm = require(script.Parent.Calm)
local Ending = require(script.Parent.Ending)
local Meters = require(script.Parent.Meters)

type ActionArgs = Context.ActionArgs
type ActionResult = Context.ActionResult
type ServerContext = Context.ServerContext
type Session = Context.Session

-- What Trip hears from a delivery: each beast that went into the pen, and the end of the batch.
export type Hooks = {
	read delivered: (session: Session, beastId: string) -> (),
	read finished: (session: Session) -> (),
}

local SCOPE = "Trip"

local Delivery = {}

local ctx: ServerContext
local hooks: Hooks

-- The beast that waits in the arms of each session for room in its full pen. No other module
-- writes it.
local waiting: { [Session]: string } = {}

-- The pen entry of `beastId` while it is in the arms of `session` and can still be delivered.
local function carriedEntry(session: Session, beastId: string): Economy.PenEntry?
	local beast = ctx.Beasts.get(beastId)
	if beast == nil or BeastFsm.next(beast.state, "Delivered") == nil then
		return nil
	end
	if table.find(Meters.ids(session), beastId) == nil then
		return nil
	end
	return { species = beast.species, mutation = beast.mutation, size = beast.size }
end

-- Says which beast waits in the arms of `session`, or that none does, and tells the client once.
local function setWaiting(session: Session, beastId: string?)
	if waiting[session] == beastId then
		return
	end
	waiting[session] = beastId
	local entry = if beastId then carriedEntry(session, beastId) else nil
	ctx.PlayerStateSync.set(session, "fullPen", entry)
end

-- Takes `beastId` out of the arms of `session` into the pen side of the world: Delivered.
local function takeIn(session: Session, beastId: string)
	Meters.remove(session, beastId)
	if not ctx.Beasts.apply(beastId, "Delivered") then
		Log.count(SCOPE, "deliver_failed")
	end
	if waiting[session] == beastId then
		setWaiting(session, nil)
	end
end

-- Asks for a save of what was delivered, grouped with the others of the session (decision D75),
-- and tells Trip, beast by beast and then the end of the batch.
local function finish(session: Session, deliveredIds: { string })
	if not ctx.Persistence.saveSoon(session) then
		Log.count(SCOPE, "save_failed")
	end
	for _, beastId in deliveredIds do
		hooks.delivered(session, beastId)
	end
	hooks.finished(session)
end

-- Moves `beastId` from the arms of `session` into its pen. A beast that is no longer Carried
-- leaves the arms without going in, and is counted. Returns whether it went in; false, and still in
-- the arms, for one the full pen has no room for.
local function deliverOne(session: Session, beastId: string): boolean
	local entry = carriedEntry(session, beastId)
	if entry == nil then
		Meters.remove(session, beastId)
		Log.count(SCOPE, "deliver_failed")
		return false
	end
	-- Checked and admitted with no wait in between: the beast is Carried until takeIn.
	if not ctx.Pen.admit(session, entry) then
		return false
	end
	takeIn(session, beastId)
	return true
end

-- The first beast `session` carries that may go into the pen: an awake one stays in the cart.
local function firstAsleep(session: Session): string?
	for _, beastId in Meters.ids(session) do
		if not Meters.isAwake(session, beastId) then
			return beastId
		end
	end
	return nil
end

-- Moves what `session` carries into its pen, as far as it has room, and asks for a save. An awake
-- beast in the cart does not go in: it waits there until a Calm puts it back to sleep (D77). One that
-- throws stays in the arms and stops none of the others; its failure goes on once they are told of.
local function deliver(session: Session)
	if session.state ~= "ready" or session.profile == nil or Meters.count(session) == 0 then
		return
	end
	local deliveredIds, failure = {}, nil :: string?
	local close = Ending.closest(session)
	for _, beastId in Meters.ids(session) do
		if Meters.isAwake(session, beastId) then
			continue
		end
		local raised = Failure.of(function()
			if deliverOne(session, beastId) then
				table.insert(deliveredIds, beastId)
			end
		end)
		failure = failure or raised
	end
	if close and table.find(deliveredIds, close.beastId) then
		Ending.arrived(session, close)
	end
	if #deliveredIds > 0 then
		finish(session, deliveredIds)
	end
	if failure then
		error(failure, 0)
	end
end

-- Takes in `beastId`, which waited for room in the arms of `session`, and tells of it: one that got home
-- just in time did so before it waited.
local function bringIn(session: Session, beastId: string)
	local close = Ending.closest(session)
	takeIn(session, beastId)
	if close and close.beastId == beastId then
		Ending.arrived(session, close)
	end
	finish(session, { beastId })
end

-- ResolveFullPen with index 0: sells the beast that waits, which counts as delivered.
local function sellArriving(
	session: Session,
	beastId: string,
	entry: Economy.PenEntry
): ActionResult
	local price = EconomyRules.sellValue(entry)
	local paid = ctx.Wallet.change(session, price, "sell")
	if not paid.ok then
		return paid
	end
	bringIn(session, beastId)
	return Result.ok(price)
end

-- ResolveFullPen with an index of the pen: sells that beast and lets the one that waits in, unless
-- the pen would still have no room for it (a pen loaded above its capacity, decision D64).
local function swap(
	session: Session,
	beastId: string,
	entry: Economy.PenEntry,
	sold: { index: number, expected: Economy.PenEntry }
): ActionResult
	if ctx.Pen.countOf(session) - 1 >= ctx.Pen.capacityOf(session) then
		return Result.fail("still_full")
	end
	local sale = ctx.Pen.sell(session, sold.index, sold.expected)
	if not sale.ok then
		return sale
	end
	if not ctx.Pen.admit(session, entry) then
		-- The pen had room a moment ago and nothing waited since: a bug, counted; the beast waits on.
		Log.count(SCOPE, "admit_failed")
		return sale
	end
	bringIn(session, beastId)
	return sale
end

-- Stores the context and what Trip hears from a delivery. Must not yield.
function Delivery.init(context: ServerContext, tripHooks: Hooks)
	ctx = context
	hooks = tripHooks
end

-- Holds the bars of `session` in the player's own delivery zone and delivers there; a beast the
-- full pen has no room for waits in the arms, and the client hears of it, until the player leaves
-- the zone (decision D66).
function Delivery.check(session: Session, position: Vector3?)
	-- A session that is not ready (one whose profile session the store ended, decision D68) moves
	-- no beast and no coin: for it the zone is just ground.
	local inside = position ~= nil
		and session.state == "ready"
		and session.profile ~= nil
		and ctx.World.isInDeliveryZone(session, position)
	Meters.setZone(session, inside)
	if inside then
		Calm.refill(session)
		deliver(session)
	end
	setWaiting(session, if inside then firstAsleep(session) else nil)
end

-- The handler of ResolveFullPen { index, species, mutation, size }, in the own delivery zone, as the
-- server sees the player: index 0 sells the beast that waits, another index sells that beast of
-- the pen to make room for it. Species, mutation and size guard what is sold.
function Delivery.resolve(session: Session, args: ActionArgs): ActionResult
	if session.state ~= "ready" then
		return Result.fail("not_ready")
	end
	local position = ctx.Movement.positionOf(session)
	if position == nil or not ctx.World.isInDeliveryZone(session, position) then
		return Result.fail("too_far")
	end
	local beastId = waiting[session]
	local entry = if beastId then carriedEntry(session, beastId) else nil
	if beastId == nil or entry == nil or Meters.isAwake(session, beastId) then
		return Result.fail("nothing_waiting")
	end
	local expected: Economy.PenEntry =
		{ species = args.species, mutation = args.mutation, size = args.size }
	if args.index ~= 0 then
		return swap(session, beastId, entry, { index = args.index, expected = expected })
	end
	if not EconomyRules.sameEntry(expected, entry) then
		return Result.fail("no_such_beast")
	end
	return sellArriving(session, beastId, entry)
end

-- Forgets the beast that waits for `session`, whose player is leaving.
function Delivery.forget(session: Session)
	waiting[session] = nil
end

return Delivery
