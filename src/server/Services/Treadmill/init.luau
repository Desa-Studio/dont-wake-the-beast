--!strict
-- Treadmill: the Speed each player trains on their own treadmill, as a function of time (decision
-- D71), and the Energy Drink (D72). The only module that writes `profile.speed` and
-- `profile.drinkUntil`. A player gets on from the rectangle of their own treadmill with nothing in
-- their arms; one loop credits everyone who trains every TickSeconds (Training), and getting off,
-- walking, jumping, dying, a new character, loading a beast or leaving stops it, credited up to that
-- moment. Who trains may pop a bubble now and then for a little more (Bubbles).
-- Nothing trains while the player is away (D26); the drink, saved in Unix time, runs out anyway.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Treadmill)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local BubbleRules = require(ReplicatedStorage.Shared.Rules.BubbleRules)
local TreadmillRules = require(ReplicatedStorage.Shared.Rules.TreadmillRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local Bubbles = require(script.Bubbles)
local Training = require(script.Training)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Signal<T...> = Packages.Signal<T...>

local SCOPE = "Treadmill"

local trainingChanged: Signal<Session, boolean> = Signal.new()
local bubblePopped: Signal<Session> = Signal.new()

local Treadmill = {}

Treadmill.name = "Treadmill"

-- Fires when the player gets on the treadmill (true) or off it (false).
Treadmill.TrainingChanged = trainingChanged
-- Fires with each bubble a player who trains popped.
Treadmill.BubblePopped = bubblePopped

local ctx: ServerContext
local wallTime: () -> number
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
-- When the drink of each session runs out, on the clock the clients share; nil without one.
local drinks: { [Session]: number } = {}
local lastTick = 0

local function readyProfile(session: Session): Profile.Profile?
	return if session.state == "ready" then session.profile else nil
end

-- Whether the character of `session` has a Humanoid that is alive. A dead one would train until
-- the respawn, since its death was already heard.
local function alive(session: Session): boolean
	local character = session.player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

-- The action TreadmillMount: refused without a loaded profile, with a beast in the arms, without a
-- living Humanoid and anywhere but the own treadmill (E09). A player who trains already gets ok.
local function mount(session: Session, _args: Context.ActionArgs): Context.ActionResult
	local profile = readyProfile(session)
	if profile == nil then
		return Result.fail("not_ready")
	elseif Training.isOn(session) then
		return Result.ok(true)
	elseif #ctx.Trip.cargoOf(session) > 0 then
		return Result.fail("carrying")
	elseif not alive(session) then
		return Result.fail("not_ready")
	end
	local position = ctx.Movement.positionOf(session)
	local index = ctx.World.plotOf(session)
	if position == nil or index == nil or not Training.onTreadmill(index, position) then
		return Result.fail("too_far")
	end
	local belt = WorldLayout.plot(index).runner
	-- On the belt, at the height the character had, facing -z: the plaza.
	Training.begin(session, profile.speed, CFrame.new(belt.x, position.Y, belt.z))
	return Result.ok(true)
end

-- The action TreadmillDismount: credited and off; ok also for a player who does not train.
local function dismount(session: Session, _args: Context.ActionArgs): Context.ActionResult
	Training.stop(session, true)
	return Result.ok(true)
end

-- Adds DrinkSeconds to the drink of `session`, saved in Unix time (D72), and returns when it ends on the clock
-- the clients share.
local function drink(session: Session, profile: Profile.Profile): number
	local at = Training.now()
	local ends = TreadmillRules.extendDrink(drinks[session] or 0, at)
	drinks[session] = ends
	profile.drinkUntil = wallTime() + (ends - at)
	ctx.PlayerStateSync.set(session, "drinkUntil", ends)
	-- A training in progress is credited until now at its old boost; the next one gets the new end.
	Training.refresh(session, at)
	return ends
end

-- The action BuyEnergyDrink: charges the price of the treadmill level through Wallet and gives
-- the drink. Everything that can throw runs before the payment. Answers the end of the drink on the clock the clients share.
local function buyDrink(session: Session, _args: Context.ActionArgs): Context.ActionResult
	local profile = readyProfile(session)
	if profile == nil then
		return Result.fail("not_ready")
	end
	local price = TreadmillRules.drinkPrice(Treadmill.levelOf(session))
	local paid = ctx.Wallet.change(session, -price, "drink")
	if not paid.ok then
		return Result.fail(if paid.code == "insufficient" then "no_coins" else paid.code)
	end
	local ends = drink(session, profile)
	if not ctx.Persistence.saveSoon(session) then
		Log.count(SCOPE, "save_failed")
	end
	return Result.ok(ends)
end

-- The action PopBubble: gives what bubble `args.bubble` is worth, which it answers, if it is the one that is
-- out now and was not popped before. The clock is the limit: however often a client asks, there is one
-- every Every seconds.
local function popBubble(session: Session, args: Context.ActionArgs): Context.ActionResult
	local training, at = Training.of(session), Training.now()
	-- Reason: the schema of the action checked that it is a whole number.
	local number = args.bubble :: number
	if readyProfile(session) == nil or training == nil or not Bubbles.take(session, number, at) then
		return Result.fail("not_ready")
	end
	local gain = BubbleRules.gain(training, at, number)
	Treadmill.addSpeed(session, gain)
	bubblePopped:Fire(session)
	return Result.ok(gain)
end

-- Forgets, and clears for the client, every drink that ran out by `at`.
local function expireDrinks(at: number)
	for session, ends in drinks do
		if at >= ends then
			drinks[session] = nil
			ctx.PlayerStateSync.set(session, "drinkUntil", nil)
		end
	end
end

-- The loop of the module: takes off who walks every frame and, every TickSeconds, credits everyone
-- who trains and ends the drinks that ran out.
local function tick()
	local clockNow = ctx.deps.clock()
	Training.watch(clockNow)
	if clockNow - lastTick < Config.TickSeconds then
		return
	end
	lastTick = clockNow
	debug.profilebegin(SCOPE)
	local at = Training.now()
	Training.tick(at)
	expireDrinks(at)
	debug.profileend()
end

-- Tells the client of a session that got ready its Speed and the end of a drink still running,
-- moved from Unix time to the clock the clients share. A saved end that is not a finite number
-- (NaN compares false) is no drink. ProfileRules.validate refuses such a profile today; the guard
-- stays because it costs one comparison and keeps an endless drink out if that check ever changes.
local function ready(session: Session)
	local profile = readyProfile(session)
	if profile == nil then
		return
	end
	ctx.PlayerStateSync.set(session, "speed", profile.speed)
	local left = profile.drinkUntil - wallTime()
	if left > 0 and profile.drinkUntil < math.huge then
		local ends = Training.now() + left
		drinks[session] = ends
		ctx.PlayerStateSync.set(session, "drinkUntil", ends)
	end
end

-- Follows `session`: a new character takes the player off, credited; closing forgets it all.
local function track(session: Session)
	session.trove:Connect(session.player.CharacterAdded, function()
		Training.stop(session, true)
	end)
	session.trove:Add(function()
		Training.stop(session, false)
		drinks[session] = nil
	end)
end

-- Takes the player of `session` off, credited.
local function getOff(session: Session)
	Training.stop(session, true)
end

-- Stores dependencies and creates state. Must not yield. Throws without `deps.wallTime`: the end
-- of the drink is saved in Unix time, and no other clock means the same on the next server.
function Treadmill.init(context: ServerContext)
	ctx = context
	wallTime = assert(context.deps.wallTime, "Treadmill needs deps.wallTime")
	Bubbles.init(context)
	Training.init(context, {
		boostOf = function(session: Session): number
			return drinks[session] or 0
		end,
		changed = function(session: Session, on: boolean)
			Bubbles.follow(session, if on then Training.now() else nil)
			trainingChanged:Fire(session, on)
		end,
	})
end

-- Registers the four actions, follows the sessions, the beasts loaded and the closing ones, and
-- starts the loop that credits the Speed.
function Treadmill.start()
	lastTick = ctx.deps.clock()
	ctx.NetRouter.handle("TreadmillMount", mount)
	ctx.NetRouter.handle("TreadmillDismount", dismount)
	ctx.NetRouter.handle("BuyEnergyDrink", buyDrink)
	ctx.NetRouter.handle("PopBubble", popBubble)
	connections:Add(ctx.PlayerSession.observe(track))
	connections:Connect(ctx.PlayerSession.SessionReady, ready)
	-- Credited before Persistence gives the profile back.
	connections:Connect(ctx.PlayerSession.SessionClosing, getOff)
	connections:Connect(ctx.Trip.BeastLoaded, getOff)
	-- What the shop sells changes the gain: credited until now at the old one.
	local shop: Context.ShopService? = ctx.Shop
	if shop then
		connections:Connect(shop.BonusChanged, function(session: Session)
			Training.refresh(session, Training.now())
		end)
	end
	connections:Connect(ctx.deps.frame, tick)
	for _, session in ctx.PlayerSession.all() do
		ready(session)
	end
end

-- The Speed the profile of `session` holds; 0 while the profile is not loaded.
function Treadmill.speedOf(session: Session): number
	local profile = session.profile
	return if profile then profile.speed else 0
end

-- The treadmill level of `session`, which is its number of rebirths (decision D10); 0 while the
-- profile is not loaded.
function Treadmill.levelOf(session: Session): number
	local profile = session.profile
	return if profile then profile.rebirths else 0
end

-- Whether the player of `session` is training.
function Treadmill.isTraining(session: Session): boolean
	return Training.isOn(session)
end

-- Takes the player of `session` off without crediting and sets the Speed to 0, as a rebirth does.
function Treadmill.resetSpeed(session: Session)
	Training.stop(session, false)
	local profile = readyProfile(session)
	if profile then
		Training.writeSpeed(session, profile, 0)
	end
end

-- Adds `amount` Speed to `session`. A player who trains is credited first and starts a new
-- training from the sum, so the next credit does not overwrite it. Throws on an amount that is
-- not a finite number above 0; does nothing while the profile is not loaded.
function Treadmill.addSpeed(session: Session, amount: number)
	if not (amount > 0 and amount < math.huge) then
		error(`Treadmill.addSpeed: the amount must be a finite number above 0, got {amount}`, 2)
	end
	local profile = readyProfile(session)
	if profile == nil then
		return
	end
	local at = Training.now()
	Training.refresh(session, at)
	if Training.writeSpeed(session, profile, profile.speed + amount) then
		Training.restartFromProfile(session, at)
	end
end

-- Gives `session` an Energy Drink, as one bought but without a price; does nothing while the profile is not loaded.
function Treadmill.giveDrink(session: Session)
	local profile = readyProfile(session)
	if profile then
		drink(session, profile)
	end
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.TreadmillService = Treadmill

return service
