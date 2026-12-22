--!strict
-- Cage: what the cargo of a cart that is out does to the cart (decision D77). Trip owns the
-- cargo; Carts owns the cart and its cage. Each check of Trip tells Carts how much the awake beasts
-- take from the cage and whether anything is restless, and slows nothing else: the other bars
-- drain faster while one is awake. A spec that boots without Carts carries in the arms only.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Trip)
local CartRules = require(ReplicatedStorage.Shared.Rules.CartRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local Meters = require(script.Parent.Meters)

type ServerContext = Context.ServerContext
type Session = Context.Session

-- What the last check told Carts about the cargo of one session.
type Seen = { read awakeKey: string, read restless: boolean, read awake: boolean }

local NOTHING_SEEN: Seen = table.freeze({ awakeKey = "", restless = false, awake = false })

local Cage = {}

local ctx: ServerContext
-- What each session's last check saw. No other module writes it.
local seen: { [Session]: Seen } = {}

-- The carts, or nil in a spec that boots without them.
local function cartsOf(): Context.CartsService?
	return ctx.Carts
end

-- Stores the context. Must not yield.
function Cage.init(context: ServerContext)
	ctx = context
end

-- Whether the player of `session` pulls their cart now: what they carry rides in it.
function Cage.isOut(session: Session): boolean
	local carts = cartsOf()
	return carts ~= nil and carts.isOut(session)
end

-- How many beasts the player of `session` can carry: the slots of the cart that is out, or the
-- arms.
function Cage.slotsOf(session: Session): number
	local carts = cartsOf()
	return if carts then carts.slotsOf(session) else Config.ArmSlots
end

-- How much the cargo of `session` weighs and whether any of it is restless: in a cart that is out
-- the weight counts half.
function Cage.loadOf(session: Session): TripTypes.Load
	local load = Meters.load(session)
	if not Cage.isOut(session) then
		return load
	end
	return { weight = CartRules.loadWeight(load.weight), restless = load.restless }
end

-- Whether the cage of the cart `session` pulls ran out: Carts breaks it on its own check, and
-- meanwhile nothing in it goes into the pen.
function Cage.spent(session: Session): boolean
	local carts = cartsOf()
	local view = if carts and carts.isOut(session) then carts.viewOf(session) else nil
	return view ~= nil and CartRules.emptyAt(view.cage) <= Meters.now()
end

-- One check of Trip with the cart of `session` out and `awakeIds` awake in it, in cargo order:
-- when the awake ones change, the other bars drain faster or back at their pace and the cage loses
-- what they take; the cart shows whether anything is restless or awake.
function Cage.check(session: Session, awakeIds: { string })
	local carts = cartsOf()
	if carts == nil then
		return
	end
	local last = seen[session] or NOTHING_SEEN
	local now: Seen = {
		awakeKey = table.concat(awakeIds, ","),
		restless = Meters.load(session).restless,
		awake = #awakeIds > 0,
	}
	if now.awakeKey ~= last.awakeKey then
		local species = {}
		for _, beastId in awakeIds do
			table.insert(species, Meters.speciesOf(session, beastId))
		end
		Meters.setFactor(session, CartRules.drainFactor(#awakeIds))
		carts.setCageDamage(session, CartRules.cageRate(species))
	end
	if now.restless ~= last.restless or now.awake ~= last.awake then
		carts.setRestless(session, now.restless, now.awake)
	end
	seen[session] = now
end

-- Leaves the cage of the cart `session` pulls, if one is out, at `life` and losing nothing until the
-- beasts awake in it change: 0 while its cargo waits in the escape window, SecondChanceCage once it
-- sleeps again or is gone and the cart stays.
function Cage.leaveAt(session: Session, life: number)
	local carts = cartsOf()
	if carts then
		carts.setCageDamage(session, 0)
		carts.setCage(session, life)
	end
end

-- Shows on each beast of `session` the slot of the cart it rides in, 1 to n in cargo order, or
-- none while the cart is not out.
function Cage.reslot(session: Session)
	local out = Cage.isOut(session)
	for index, beastId in Meters.ids(session) do
		ctx.Beasts.setSlot(beastId, if out then index else nil)
	end
end

-- Forgets what the checks saw for `session`, whose cargo is gone with the cart or the player: the
-- bars drain at their own pace again and the cage loses nothing (a broken cart ignores it).
function Cage.forget(session: Session)
	seen[session] = nil
	Meters.setFactor(session, 1)
	local carts = cartsOf()
	if carts then
		carts.setCageDamage(session, 0)
		carts.setRestless(session, false, false)
	end
end

return Cage
