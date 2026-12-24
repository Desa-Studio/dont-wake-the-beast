--!strict
-- Carts: the cart of each player (decision D77). A player with a cart takes it out hitched behind
-- them, parks it on their own plot, and loads what they capture into it. Its cage is a function
-- of server time, like a sleep bar: the awake beasts Trip reports take life from it, the own
-- delivery zone fills it, and a cage that runs out breaks the cart, which comes back 20 s after
-- its owner reaches their plot or at once for coins. The only module that writes
-- `profile.cartBroken` and publishes the `cart` key (decision D79: a broken cart is saved).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local CartsConfig = require(ReplicatedStorage.Shared.Config.Carts)
local Trip = require(ReplicatedStorage.Shared.Config.Trip)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local CartRules = require(ReplicatedStorage.Shared.Rules.CartRules)
local CartTypes = require(ReplicatedStorage.Shared.Types.Cart)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Actions = require(script.Actions)
local Body = require(script.Body)
local Repair = require(script.Repair)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Signal<T...> = Packages.Signal<T...>
type State = Body.State

local SCOPE = "Carts"

local cartBroke: Signal<Session> = Signal.new()
local cartChanged: Signal<Session> = Signal.new()

local Carts = {}

Carts.name = "Carts"

-- Fires when the cart of a session broke, after its state was changed and published.
Carts.CartBroke = cartBroke
-- Fires after the cart of a session changed: taken out, parked, broken, repaired or replaced.
Carts.CartChanged = cartChanged

local ctx: ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
-- The cart of each ready session that has one. No other module writes it.
local carts: { [Session]: State } = {}
local lastCheck = 0

-- Tells the client of `session` its cart as it is now, and shows its cage to everyone.
local function publish(session: Session, state: State)
	ctx.PlayerStateSync.set(session, "cart", Body.viewOf(state))
	Body.showCage(state)
end

-- Moves the cart of `session` to `mode`, puts its body there, tells the client and its peers. With
-- `isResting` it only waits there for its owner.
local function putIn(session: Session, state: State, mode: CartTypes.CartMode, isResting: boolean)
	state.mode, state.isResting = mode, isResting
	publish(session, state)
	Body.place(session, state)
	cartChanged:Fire(session)
end

-- Moves the cart of `session` to `mode` to stay.
local function setMode(session: Session, state: State, mode: CartTypes.CartMode)
	putIn(session, state, mode, false)
end

local function saveSoon(session: Session)
	if not ctx.Persistence.saveSoon(session) then
		Log.count(SCOPE, "save_failed")
	end
end

-- The cart breaks: its body goes and Trip lets its load go (CartBroke).
local function breakCart(session: Session, state: State)
	local profile = session.profile
	state.cage = CartRules.cageStart(0, Body.now(), 0)
	state.restless, state.awake = false, false
	state.repairAt = if Body.onOwnPlot(session) then CartRules.repairAt(Body.now()) else nil
	if profile then
		profile.cartBroken = true
	end
	setMode(session, state, "broken")
	cartBroke:Fire(session)
	saveSoon(session)
end

-- One pass over the cart of `session` at `at`: a cage that ran out breaks it, unless Trip holds its
-- cargo; the own zone fills it; and, when `due`, one that rests goes back to an owner who left the
-- treadmill, and a broken one counts down from its owner's arrival.
local function checkOne(session: Session, state: State, at: number, due: boolean)
	if state.mode == "out" then
		if CartRules.emptyAt(state.cage) <= at then
			if not ctx.Trip.holdsCage(session) then
				breakCart(session, state)
			end
			return
		end
		local position = ctx.Movement.positionOf(session)
		local inZone = position ~= nil
			and ctx.World.isInDeliveryZone(session, position)
			and ctx.Movement.hasWalked(session)
		if inZone and CartRules.cageAt(state.cage, at) < state.cageMax then
			state.cage = Body.cageOf(state, state.cageMax, state.cage.rate)
			publish(session, state)
		end
	elseif state.isResting then
		-- With a beast in their arms the cart stays, as when they ask for it (Actions).
		local isFree = not ctx.Treadmill.isTraining(session) and #ctx.Trip.cargoOf(session) == 0
		if due and isFree and Body.isOffTreadmill(session, state) then
			setMode(session, state, "out")
		end
	elseif state.mode == "broken" and due then
		if state.repairAt == nil and Body.onOwnPlot(session) then
			state.repairAt = CartRules.repairAt(at)
			publish(session, state)
		elseif state.repairAt and state.repairAt <= at then
			Repair.home(session)
		end
	end
end

-- The one loop of the module. A cart that is out is looked at every frame, so its cage is decided
-- on the frame its owner reaches the zone, whichever of Carts and Trip runs first; a broken one
-- every CheckSeconds. A session that throws is counted and the others go on.
local function check()
	local clock = ctx.deps.clock()
	local due = clock - lastCheck >= CartsConfig.CheckSeconds
	if due then
		lastCheck = clock
	end
	debug.profilebegin(SCOPE)
	local at = Body.now()
	for session, state in carts do
		local ok, problem = pcall(checkOne, session, state, at, due)
		if not ok then
			Log.count(SCOPE, "check_failed")
			Log.warn(SCOPE, tostring(problem))
		end
	end
	debug.profileend()
end

-- Gives a session that became ready the cart its rebirths give: broken if it was saved broken (its
-- player appears on their plot, so it counts down at once), out and full otherwise.
local function setup(session: Session)
	local profile = session.profile
	local index = Body.indexOf(session)
	if session.state ~= "ready" or profile == nil or index == 0 or carts[session] then
		return
	end
	local state = Body.fresh(session, index, profile.cartBroken)
	carts[session] = state
	setMode(session, state, state.mode)
end

-- A rebirth may give another cart: the row changes and a whole cart gets its new full cage.
local function rebirthed(session: Session)
	local state = carts[session]
	if state == nil then
		setup(session)
		return
	end
	state.index = math.max(state.index, Body.indexOf(session))
	state.cageMax = Body.maxOf(session, state.index)
	if state.mode ~= "broken" then
		state.cage = Body.cageOf(state, state.cageMax, state.cage.rate)
	end
	putIn(session, state, state.mode, state.isResting)
end

-- A Cage level bought raises the maximum; a cage that loses nothing is filled to it, but for one at
-- 0, which waits for a Second Chance.
local function upgraded(session: Session, name: Economy.UpgradeName)
	local state = carts[session]
	if name ~= "Cage" or state == nil then
		return
	end
	state.cageMax = Body.maxOf(session, state.index)
	if state.mode ~= "broken" and state.cage.rate == 0 and state.cage.value > 0 then
		state.cage = Body.cageOf(state, state.cageMax, 0)
	end
	publish(session, state)
end

-- Puts the cart of `session` behind its player again, if it is out: after a teleport, a put back
-- or a new character.
local function rehitch(session: Session)
	local state = carts[session]
	if state and state.mode == "out" then
		Body.place(session, state)
	end
end

-- The player of `session` got on their treadmill: a cart that was out waits in its place, not across the
-- belt (spec 007, J2), until they walk away (checkOne). Who trains carries nothing.
local function trained(session: Session, isOn: boolean)
	local state = carts[session]
	if isOn and state and session.state == "ready" and state.mode == "out" then
		putIn(session, state, "parked", true)
	end
end

-- Forgets the cart of a session that is closing, and takes its body out of the world. What was
-- saved stays as it was: a closing session writes nothing (decision D68).
local function forget(session: Session)
	local state = carts[session]
	if state then
		Body.drop(state)
		carts[session] = nil
	end
end

-- Follows `session`: its cart comes with a ready profile and goes when it closes.
local function track(session: Session)
	session.trove:Connect(session.player.CharacterAdded, function()
		rehitch(session)
	end)
	session.trove:Add(function()
		forget(session)
	end)
	setup(session)
end

-- Stores dependencies and makes the folder of the carts where the server has a world. Must not
-- yield.
function Carts.init(context: ServerContext)
	ctx = context
	Body.init(context, connections)
	local function stateOf(session: Session): State?
		return carts[session]
	end
	Repair.init({ stateOf = stateOf, setMode = setMode, saveSoon = saveSoon })
	Actions.init(context, { stateOf = stateOf, setMode = setMode, repair = Repair.home })
end

-- Answers the cart actions, follows the sessions and what changes a cart, and starts the loop.
function Carts.start()
	lastCheck = ctx.deps.clock()
	ctx.NetRouter.handle("CartTakeOut", Actions.mover("out"))
	ctx.NetRouter.handle("CartPark", Actions.mover("parked"))
	ctx.NetRouter.handle("CartRepair", Actions.repair)
	connections:Add(ctx.PlayerSession.observe(track))
	connections:Connect(ctx.PlayerSession.SessionReady, setup)
	connections:Connect(ctx.PlayerSession.SessionClosing, forget)
	connections:Connect(ctx.Upgrades.UpgradeBought, upgraded)
	connections:Connect(ctx.Movement.Teleported, rehitch)
	connections:Connect(ctx.Movement.PutBack, rehitch)
	local rebirth: Context.RebirthService? = ctx.Rebirth
	if rebirth then
		connections:Connect(rebirth.Rebirthed, rebirthed)
	end
	local treadmill: Context.TreadmillService? = ctx.Treadmill
	if treadmill then
		connections:Connect(treadmill.TrainingChanged, trained)
	end
	connections:Connect(ctx.deps.frame, check)
end

-- The cart of `session` as its client sees it; nil without a cart.
function Carts.viewOf(session: Session): CartTypes.CartView?
	local state = carts[session]
	return if state then Body.viewOf(state) else nil
end

-- The slots of the cart while it is out; Config/Trip.ArmSlots otherwise.
function Carts.slotsOf(session: Session): number
	local state = carts[session]
	return if state and state.mode == "out"
		then CartsConfig.Carts[state.index].Slots
		else Trip.ArmSlots
end

-- Whether the cart of `session` is out, hitched to its player.
function Carts.isOut(session: Session): boolean
	local state = carts[session]
	return state ~= nil and state.mode == "out"
end

-- What the awake beasts in the cart take from the cage each second, from now on. Only a cart that
-- is out has anything in it.
function Carts.setCageDamage(session: Session, perSecond: number)
	local state = carts[session]
	if state == nil or state.mode ~= "out" then
		return
	end
	local cage = CartRules.cageSet(state.cage, Body.now(), perSecond)
	if cage ~= state.cage then
		state.cage = cage
		publish(session, state)
	end
end

-- Shows on the cart's model whether anything in it is restless and whether anything is awake.
function Carts.setRestless(session: Session, restless: boolean, awake: boolean)
	local state = carts[session]
	if state then
		state.restless, state.awake = restless, awake
		Body.showFlags(state)
	end
end

-- Brings a broken cart back now, with its cage full, on the plot or, for Instant Repair, beside its
-- owner wherever they are. false when it is not broken. `repairHere` leaves the save to its caller.
Carts.repair = Repair.home
Carts.repairHere = Repair.here

-- Leaves the cage of a cart that is out at `value`, up to its maximum; it goes on losing what the
-- awake beasts take.
function Carts.setCage(session: Session, value: number)
	local state = carts[session]
	if state and state.mode == "out" then
		state.cage = Body.cageOf(state, value, state.cage.rate)
		publish(session, state)
	end
end

-- Whether the cart of `session` is broken.
function Carts.isBroken(session: Session): boolean
	local state = carts[session]
	return state ~= nil and state.mode == "broken"
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.CartsService = Carts

return service
