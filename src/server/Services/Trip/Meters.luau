--!strict
-- Meters: what each player carries, in the order it was loaded, with the sleep bar of each beast.
-- A bar is a function of server time (SleepRules, decision D53): it is rewritten only on events,
-- and only then sent to its carrier's client. A bar stops while anything holds its cargo: the own
-- delivery zone or a Calm on it (decision D58); Holds keeps those causes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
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
	ctx.PlayerStateSync.set(session, "trip", MeterViews.views(cargo.bars))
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

-- How many causes SleepRules.hold sees for the cargo of `session`: any, or none.
local function holdsOf(session: Session): number
	return if Holds.isHeld(session) then 1 else 0
end

-- Stops every bar of `session`, or lets it fall again at its drain, as its cargo starts or stops
-- being held.
local function applyHolds(session: Session)
	local cargo = cargos[session]
	if cargo == nil then
		return
	end
	local now = Meters.now()
	local holds = holdsOf(session)
	local changed = false
	for _, bar in cargo.bars do
		local before = bar.state
		bar.state = SleepRules.hold(before, now, rateOf(cargo, bar), holds)
		changed = changed or bar.state ~= before
	end
	if changed then
		publish(session, cargo)
	end
end

-- Stores the context. Must not yield.
function Meters.init(context: ServerContext)
	ctx = context
	Holds.init({ now = Meters.now, changed = applyHolds })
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

-- Puts `beastId`, of `species`, in the arms of `session` with its bar at `value`, falling at the
-- drain of its species, slowed by the player's Soft Grip as it is now (decision D65), unless
-- something holds the cargo.
function Meters.add(session: Session, beastId: string, species: string, value: number)
	local cargo = cargos[session]
	if cargo == nil then
		return
	end
	local now = Meters.now()
	local softGrip = ctx.Upgrades.effect(session, "SoftGrip")
	local baseRate = SleepRules.rateFor(BeastRegistry.get(species).sleepDrain, softGrip)
	local state = SleepRules.start(value, now, baseRate * cargo.factor)
	local mood = SleepRules.stateOf(state.value)
	table.insert(cargo.bars, {
		id = beastId,
		species = species,
		state = SleepRules.hold(state, now, baseRate * cargo.factor, holdsOf(session)),
		baseRate = baseRate,
		mood = mood,
	})
	ctx.Beasts.setMood(beastId, mood)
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

-- Takes from every bar of `session`, now, `loss` points and what its species' drain takes in
-- `seconds`. Never below 0.
local function take(session: Session, loss: number, seconds: number)
	local cargo = cargos[session]
	if cargo == nil or #cargo.bars == 0 then
		return
	end
	local now = Meters.now()
	for _, bar in cargo.bars do
		bar.state = SleepRules.bump(bar.state, now, loss + rateOf(cargo, bar) * seconds)
	end
	publish(session, cargo)
end

-- Takes `loss` points from every bar of `session`, now.
function Meters.bump(session: Session, loss: number)
	take(session, loss, 0)
end

-- Takes from every bar of `session` the drain of `seconds`: what a Calm that did not complete held
-- back (decision D59).
function Meters.drain(session: Session, seconds: number)
	take(session, 0, math.max(0, seconds))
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
		publish(session, cargo)
	end
end

-- What the lowest bar of `session` holds now, or nil without cargo.
function Meters.lowest(session: Session): number?
	local now = Meters.now()
	local bar = MeterViews.lowest(barsOf(session), now)
	return if bar then SleepRules.meterAt(bar.state, now) else nil
end

-- Whether any bar of `session` is below SleepMax now: something a Calm can raise.
function Meters.belowMax(session: Session): boolean
	return MeterViews.belowMax(barsOf(session), Meters.now())
end

-- Raises the lowest bar of `session` by a Calm that completed now.
function Meters.calm(session: Session)
	local now = Meters.now()
	local cargo, bar = cargos[session], MeterViews.lowest(barsOf(session), now)
	if cargo and bar then
		bar.state = SleepRules.calm(bar.state, now)
		publish(session, cargo)
	end
end

-- Makes every bar of `session` that nothing holds fall at its drain times `factor` from now: 1,
-- or AwakeDrainFactor while a beast in the cart is awake (decision D77).
function Meters.setFactor(session: Session, factor: number)
	local cargo = cargos[session]
	if cargo == nil or cargo.factor == factor then
		return
	end
	cargo.factor = factor
	local now = Meters.now()
	local holds = holdsOf(session)
	for _, bar in cargo.bars do
		bar.state = SleepRules.hold(bar.state, now, rateOf(cargo, bar), holds)
	end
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

-- The species of `beastId`, carried by `session`. Throws when it is not there.
function Meters.speciesOf(session: Session, beastId: string): string
	return assert(barOf(session, beastId), "Meters: the beast is not carried").species
end

-- Says whether the player of `session` stands in their own delivery zone, which holds the bars.
function Meters.setZone(session: Session, inside: boolean)
	Holds.hold(session, "zone", inside)
end

-- Shows the mood of every bar of `session` that changed on its model, Awake included, and returns
-- the ids of the beasts whose bar is at 0, in cargo order: they are awake.
function Meters.update(session: Session): { string }
	local cargo = cargos[session]
	local awake = {}
	if cargo == nil then
		return awake
	end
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
