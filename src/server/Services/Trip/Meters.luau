--!strict
-- Meters: what each player carries, in the order it was loaded, with the sleep bar of each beast.
-- A bar is a function of server time (SleepRules, decision D53): it is rewritten only on events,
-- and only then sent to its carrier's client. A bar stops while anything holds its cargo: the own
-- delivery zone or a Calm on it (decision D58); Holds keeps those causes. One with a floor stops there.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Trip)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local Holds = require(script.Parent.Holds)
local MeterViews = require(script.Parent.MeterViews)

type ServerContext = Context.ServerContext
type Session = Context.Session

type Bar = MeterViews.Bar

-- The cargo of one session: its bars, and how much faster than their drain they fall while a
-- beast in a cart is awake (decision D77).
type Cargo = { bars: { Bar }, factor: number }

local Meters = {}

local ctx: ServerContext
-- The cargo of each open session. No other module writes it.
local cargos: { [Session]: Cargo } = {}

-- Tells the client of `session` what it carries and the bar of each beast.
local function publish(session: Session, cargo: Cargo)
	local ids = {}
	for _, bar in cargo.bars do
		table.insert(ids, bar.id)
	end
	ctx.PlayerStateSync.set(session, "cargo", ids)
	-- A help that says nothing does not show in the bars either (Holds).
	local quiet, now = Holds.quietSeconds(session), Meters.now()
	local falling = if quiet then MeterViews.falling(cargo.bars, cargo.factor, quiet, now) else nil
	local views = falling or MeterViews.views(cargo.bars)
	ctx.PlayerStateSync.set(session, "trip", views)
end

-- The bars of `session`, none for a session that is not tracked.
local function barsOf(session: Session): { Bar }
	local cargo = cargos[session]
	return if cargo then cargo.bars else {}
end

-- How fast `bar` of `cargo` falls when nothing holds it.
local function rateOf(cargo: Cargo, bar: Bar): number
	return bar.baseRate * cargo.factor
end

-- Stops, now, each bar of `session` while its cargo is held or it is at its floor, and lets the
-- others fall at their drain. Returns whether any changed.
local function settle(session: Session, cargo: Cargo): boolean
	local now, isHeld = Meters.now(), Holds.isHeld(session)
	local changed = false
	for _, bar in cargo.bars do
		local before = bar.state
		local isLow = MeterViews.isAtFloor(bar, now)
		if isLow and bar.floor and SleepRules.meterAt(before, now) < bar.floor then
			bar.state = SleepRules.start(bar.floor, now, 0)
		end
		local holds = if isHeld or isLow then 1 else 0
		bar.state = SleepRules.hold(bar.state, now, rateOf(cargo, bar), holds)
		changed = changed or bar.state ~= before
	end
	return changed
end

-- Settles the bars of `session` and tells its client if any changed.
local function refresh(session: Session)
	local cargo = cargos[session]
	if cargo and settle(session, cargo) then
		publish(session, cargo)
	end
end

-- What holds the bars of `session`, or where they stop, changed: they stop or fall, or only how they show does.
local function onHoldChanged(session: Session)
	local cargo = cargos[session]
	if cargo and #cargo.bars > 0 then
		settle(session, cargo)
		publish(session, cargo)
	end
end

-- Stores the context. Must not yield.
function Meters.init(context: ServerContext)
	ctx = context
	Holds.init({ now = Meters.now, changed = onHoldChanged })
end

-- The time every bar is measured on: the clock the clients share (decision D53).
function Meters.now(): number
	local serverTime = ctx.deps.serverTime
	return if serverTime then serverTime() else ctx.deps.clock()
end

-- Starts the empty cargo of a session that opened.
function Meters.track(session: Session)
	cargos[session] = { bars = {}, factor = 1 }
	Holds.track(session)
end

-- Forgets the cargo of a session that is closing.
function Meters.forget(session: Session)
	cargos[session] = nil
	Holds.forget(session)
end

-- The ids of what the player of `session` carries, in the order it was loaded.
function Meters.ids(session: Session): { string }
	local ids = {}
	for _, bar in barsOf(session) do
		table.insert(ids, bar.id)
	end
	return ids
end

-- How many beasts the player of `session` carries.
function Meters.count(session: Session): number
	return #barsOf(session)
end

-- Puts `beast` in the arms of `session` with its bar at `value`, falling at the drain of its
-- species, slowed by the player's Soft Grip as it is now (decision D65), unless something holds
-- the cargo.
function Meters.add(session: Session, beast: Beast.Record, value: number)
	local cargo = cargos[session]
	if cargo == nil then
		return
	end
	local now = Meters.now()
	local softGrip = ctx.Upgrades.effect(session, "SoftGrip")
	local baseRate = SleepRules.rateFor(BeastRegistry.get(beast.species).sleepDrain, softGrip)
	local state = SleepRules.start(value, now, baseRate * cargo.factor)
	local mood = SleepRules.stateOf(state.value)
	local bar: Bar = {
		id = beast.id,
		species = beast.species,
		size = beast.size,
		state = state,
		baseRate = baseRate,
		mood = mood,
	}
	table.insert(cargo.bars, bar)
	settle(session, cargo)
	ctx.Beasts.setMood(beast.id, mood)
	publish(session, cargo)
end

-- Takes `beastId` out of the arms of `session`. Returns false when it was not there.
function Meters.remove(session: Session, beastId: string): boolean
	local cargo = cargos[session]
	for index, bar in if cargo then cargo.bars else {} do
		if bar.id == beastId then
			table.remove(cargo.bars, index)
			publish(session, cargo)
			return true
		end
	end
	return false
end

-- Empties the arms of `session` and returns the ids that were in them.
function Meters.clear(session: Session): { string }
	local ids = Meters.ids(session)
	local cargo = cargos[session]
	if cargo and #cargo.bars > 0 then
		table.clear(cargo.bars)
		publish(session, cargo)
	end
	return ids
end

-- The least a loss leaves in a bar that holds `value`: at night no beast wakes up (spec 007, J1), so it
-- stops at ProtectedSleep, or where it is when it is lower already.
local function leastOf(value: number): number
	-- A spec may boot the trips without the night.
	local night: Context.NightService? = ctx.Night
	return if night and night.isAsleep() then math.min(value, Config.ProtectedSleep) else 0
end

-- Takes from every bar of `session`, now, `loss` points and what its species' drain takes in
-- `seconds`. Never below 0, nor below the floor of the bar, nor what wakes a beast at night, nor `least`.
local function take(session: Session, loss: number, seconds: number, least: number)
	local cargo = cargos[session]
	if cargo == nil or #cargo.bars == 0 then
		return
	end
	local now = Meters.now()
	for _, bar in cargo.bars do
		local value = SleepRules.meterAt(bar.state, now)
		local most = value - math.max(leastOf(value), math.min(value, least))
		local taken = math.min(most, loss + rateOf(cargo, bar) * seconds)
		bar.state = SleepRules.bump(bar.state, now, taken)
	end
	settle(session, cargo)
	publish(session, cargo)
end

-- Takes `loss` points from every bar of `session`, now, but none below `least` (0 by default).
function Meters.bump(session: Session, loss: number, least: number?)
	take(session, loss, 0, least or 0)
end

-- Takes from every bar of `session` the drain of `seconds`: what a Calm that did not complete held
-- back (decision D59).
function Meters.drain(session: Session, seconds: number)
	take(session, 0, math.max(0, seconds), 0)
end

-- Raises to `value`, now, every bar of `session` that is below it.
function Meters.raiseTo(session: Session, value: number)
	local cargo = cargos[session]
	local now = Meters.now()
	local changed = false
	for _, bar in if cargo then cargo.bars else {} do
		if SleepRules.meterAt(bar.state, now) < value then
			bar.state = SleepRules.start(value, now, bar.state.rate)
			changed = true
		end
	end
	if cargo and changed then
		settle(session, cargo)
		publish(session, cargo)
	end
end

-- Stops at `floor`, from now on, the bar of each beast `session` carries now, and raises to it the
-- ones below; nil lets them reach 0 again. A beast loaded later has none.
function Meters.keep(session: Session, floor: number?)
	local isNews = false
	for _, bar in barsOf(session) do
		isNews = isNews or bar.floor ~= floor
		bar.floor = floor
	end
	if isNews then
		onHoldChanged(session)
	end
end

-- Stops at `floor`, from now on, only the bar of `beastId`, unless one of `session` has a floor already.
function Meters.keepOne(session: Session, beastId: string, floor: number)
	local found: Bar? = nil
	for _, bar in barsOf(session) do
		if bar.floor then
			return
		elseif bar.id == beastId then
			found = bar
		end
	end
	if found then
		found.floor = floor
		onHoldChanged(session)
	end
end

-- Whether any bar of `session` is below SleepMax now: something a Calm can raise.
function Meters.belowMax(session: Session): boolean
	return MeterViews.belowMax(barsOf(session), Meters.now())
end

-- The bar of `session` that a Calm raises now, as its player reads them: none counts its seconds while it is safe.
local function calmedOf(session: Session): Bar?
	local cargo = cargos[session]
	local factor = if cargo == nil or Holds.isSafe(session) then 0 else cargo.factor
	return MeterViews.calmed(
		barsOf(session),
		factor,
		Holds.quietSeconds(session) or 0,
		Meters.now()
	)
end

-- Raises one bar of `session` by a Calm that completed now.
function Meters.calm(session: Session)
	local now = Meters.now()
	local cargo, bar = cargos[session], calmedOf(session)
	if cargo and bar then
		bar.state = SleepRules.calm(bar.state, now)
		settle(session, cargo)
		publish(session, cargo)
	end
end

-- The beast of `session` asleep that wakes up first, and its seconds once nothing holds it; nil and math.huge if none.
function Meters.nextAwake(session: Session): (string?, number)
	local cargo, now = cargos[session], Meters.now()
	local beastId: string?, least = nil, math.huge
	for _, bar in if cargo then cargo.bars else {} do
		local left = if cargo then MeterViews.left(bar, cargo.factor, now) else math.huge
		if left > 0 and left < least then
			beastId, least = bar.id, left
		end
	end
	return beastId, least
end

-- How many seconds the beast of `session` that a Calm raises has left: 0 for an awake one.
function Meters.calmedLeft(session: Session): number
	local cargo, bar = cargos[session], calmedOf(session)
	return if cargo and bar then MeterViews.left(bar, cargo.factor, Meters.now()) else math.huge
end

-- The species of the beast of `session` that a Calm raises; nil without any.
function Meters.calmedSpecies(session: Session): string?
	local bar = calmedOf(session)
	return if bar then bar.species else nil
end

-- Makes every bar of `session` that nothing holds fall at its drain times `factor` from now: 1,
-- or AwakeDrainFactor while a beast in the cart is awake (decision D77).
function Meters.setFactor(session: Session, factor: number)
	local cargo = cargos[session]
	if cargo == nil or cargo.factor == factor then
		return
	end
	cargo.factor = factor
	settle(session, cargo)
	publish(session, cargo)
end

-- The bar of `beastId` in the cargo of `session`, or nil when it is not there.
local function barOf(session: Session, beastId: string): Bar?
	for _, bar in barsOf(session) do
		if bar.id == beastId then
			return bar
		end
	end
	return nil
end

-- Whether the bar of `beastId`, carried by `session`, is at 0 now.
function Meters.isAwake(session: Session, beastId: string): boolean
	local bar = barOf(session, beastId)
	return bar ~= nil and SleepRules.stateOf(SleepRules.meterAt(bar.state, Meters.now())) == "Awake"
end

-- What the bar of each beast of `session` that is asleep holds now, by id; with `all`, also of the awake ones.
function Meters.sleeps(session: Session, all: boolean): { [string]: number }
	local now, sleeps = Meters.now(), {}
	for _, bar in barsOf(session) do
		local value = SleepRules.meterAt(bar.state, now)
		if all or SleepRules.stateOf(value) ~= "Awake" then
			sleeps[bar.id] = value
		end
	end
	return sleeps
end

-- The species of `beastId`, carried by `session`. Throws when it is not there.
function Meters.speciesOf(session: Session, beastId: string): string
	return assert(barOf(session, beastId), "Meters: the beast is not carried").species
end

-- Says whether the player of `session` stands in their own delivery zone, which holds the bars.
function Meters.setZone(session: Session, inside: boolean)
	Holds.hold(session, "zone", inside)
end

-- Stops the bars of `session` that got to their floor, shows on its model each mood that changed,
-- Awake included, and returns the ids of the beasts whose bar is at 0, in cargo order: awake.
function Meters.update(session: Session): { string }
	local cargo = cargos[session]
	local awake = {}
	if cargo == nil then
		return awake
	end
	refresh(session)
	local now = Meters.now()
	for _, bar in cargo.bars do
		local mood = SleepRules.stateOf(SleepRules.meterAt(bar.state, now))
		if mood == "Awake" then
			table.insert(awake, bar.id)
		end
		if mood ~= bar.mood then
			bar.mood = mood
			ctx.Beasts.setMood(bar.id, mood)
		end
	end
	return awake
end

-- The bar of each beast the player of `session` carries.
function Meters.views(session: Session): { TripTypes.TripBeast }
	return MeterViews.views(barsOf(session))
end

-- How much the player of `session` carries and whether any of it is restless now.
function Meters.load(session: Session): TripTypes.Load
	return MeterViews.load(barsOf(session), Meters.now())
end

return Meters
