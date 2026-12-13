--!strict
-- Delivery: the delivery zone of each player's own plot. Standing in it holds the bars of the
-- cargo and refills the Calm charges; what the player carries goes into their pen there, through
-- Pen.admit, as far as the pen has room.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Log = require(ReplicatedStorage.Shared.Infra.Log)
local BeastFsm = require(ReplicatedStorage.Shared.Rules.BeastFsm)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Calm = require(script.Parent.Calm)
local Meters = require(script.Parent.Meters)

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

-- Moves `beastId` from the arms of `session` into its pen. A beast that is no longer Carried
-- leaves the arms without going in, and is counted. Returns whether it went in; false, and still in
-- the arms, for one the full pen has no room for.
local function deliverOne(session: Session, beastId: string): boolean
	local beast = ctx.Beasts.get(beastId)
	if beast == nil or BeastFsm.next(beast.state, "Delivered") == nil then
		Meters.remove(session, beastId)
		Log.count(SCOPE, "deliver_failed")
		return false
	end
	-- Checked and admitted with no wait in between: the beast is Carried until Delivered below.
	if not ctx.Pen.admit(session, { species = beast.species, mutation = beast.mutation }) then
		return false
	end
	Meters.remove(session, beastId)
	if not ctx.Beasts.apply(beastId, "Delivered") then
		Log.count(SCOPE, "deliver_failed")
	end
	return true
end

-- Moves what `session` carries into its pen, as far as it has room, and saves at once.
local function deliver(session: Session)
	if session.profile == nil or Meters.count(session) == 0 then
		return
	end
	local deliveredIds = {}
	for _, beastId in Meters.ids(session) do
		if deliverOne(session, beastId) then
			table.insert(deliveredIds, beastId)
		end
	end
	if #deliveredIds == 0 then
		return
	end
	if not ctx.Persistence.saveNow(session) then
		Log.count(SCOPE, "save_failed")
	end
	for _, beastId in deliveredIds do
		hooks.delivered(session, beastId)
	end
	hooks.finished(session)
end

-- Stores the context and what Trip hears from a delivery. Must not yield.
function Delivery.init(context: ServerContext, tripHooks: Hooks)
	ctx = context
	hooks = tripHooks
end

-- Holds the bars of `session` in the player's own delivery zone, and delivers there.
function Delivery.check(session: Session, position: Vector3?)
	local inside = position ~= nil
		and session.profile ~= nil
		and ctx.World.isInDeliveryZone(session, position)
	Meters.setZone(session, inside)
	if inside then
		Calm.refill(session)
		deliver(session)
	end
end

return Delivery
