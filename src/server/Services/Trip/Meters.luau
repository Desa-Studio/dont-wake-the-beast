--!strict
-- Meters: what each player carries, in the order it was loaded, with the sleep bar of each beast.
-- A bar is a function of server time (SleepRules, decision D53): it is rewritten only on events,
-- and only then sent to its carrier's client. A bar stops while anything holds its cargo: the own
-- delivery zone or a Calm on it (decision D58); Holds keeps those causes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Trip)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local Holds = require(script.Parent.Holds)

type ServerContext = Context.ServerContext
type Session = Context.Session

-- One carried beast: its bar, the drain it falls at when nothing holds it and the mood its model
-- shows.
type Bar = {
	id: string,
	species: string,
	state: TripTypes.SleepState,
	baseRate: number,
	mood: TripTypes.Mood,
}

-- The cargo of one session: its bars.
type Cargo = { bars: { Bar } }

local Meters = {}

local ctx: ServerContext
-- The cargo of each open session. No other module writes it.
local cargos: { [Session]: Cargo } = {}

-- A carried beast as its carrier's client sees it.
local function viewOf(bar: Bar): TripTypes.TripBeast
	local state = bar.state
	return {
		id = bar.id,
		species = bar.species,
		value = state.value,
		at = state.at,
		rate = state.rate,
	}
end

-- Tells the client of `session` what it carries and the bar of each beast.
local function publish(session: Session, cargo: Cargo)
	local ids, views = {}, {}
	for _, bar in cargo.bars do
		table.insert(ids, bar.id)
		table.insert(views, viewOf(bar))
	end
	ctx.PlayerStateSync.set(session, "cargo", ids)
	ctx.PlayerStateSync.set(session, "trip", views)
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
		bar.state = SleepRules.hold(before, now, bar.baseRate, holds)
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
	cargos[session] = { bars = {} }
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
	local cargo = cargos[session]
	for _, bar in if cargo then cargo.bars else {} do
		table.insert(ids, bar.id)
	end
	return ids
end

-- How many beasts the player of `session` carries.
function Meters.count(session: Session): number
	local cargo = cargos[session]
	return if cargo then #cargo.bars else 0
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
	local state = SleepRules.start(value, now, baseRate)
	local mood = SleepRules.stateOf(state.value)
	table.insert(cargo.bars, {
		id = beastId,
		species = species,
		state = SleepRules.hold(state, now, baseRate, holdsOf(session)),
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

-- Takes `loss` points from every bar of `session`, now.
function Meters.bump(session: Session, loss: number)
	local cargo = cargos[session]
	if cargo == nil or #cargo.bars == 0 then
		return
	end
	local now = Meters.now()
	for _, bar in cargo.bars do
		bar.state = SleepRules.bump(bar.state, now, loss)
	end
	publish(session, cargo)
end

-- Takes from every bar of `session` what its species' drain takes in `seconds`: what a Calm that
-- did not complete held back (decision D59). Never below 0.
function Meters.drain(session: Session, seconds: number)
	local cargo = cargos[session]
	if cargo == nil or #cargo.bars == 0 then
		return
	end
	local now = Meters.now()
	for _, bar in cargo.bars do
		bar.state = SleepRules.bump(bar.state, now, bar.baseRate * math.max(0, seconds))
	end
	publish(session, cargo)
end

-- Whether any bar of `session` is below SleepMax now: something a Calm can raise.
function Meters.belowMax(session: Session): boolean
	local cargo = cargos[session]
	local now = Meters.now()
	for _, bar in if cargo then cargo.bars else {} do
		if SleepRules.meterAt(bar.state, now) < Config.SleepMax then
			return true
		end
	end
	return false
end

-- Raises the lowest bar of `session` by a Calm that completed now.
function Meters.calm(session: Session)
	local cargo = cargos[session]
	if cargo == nil then
		return
	end
	local now = Meters.now()
	local states = {}
	for _, bar in cargo.bars do
		table.insert(states, bar.state)
	end
	local index = SleepRules.lowest(states, now)
	if index then
		local bar = cargo.bars[index]
		bar.state = SleepRules.calm(bar.state, now)
		publish(session, cargo)
	end
end

-- Says whether the player of `session` stands in their own delivery zone, which holds the bars.
function Meters.setZone(session: Session, inside: boolean)
	Holds.hold(session, "zone", inside)
end

-- Shows the mood of every bar of `session` that changed on its model, and returns the ids of the
-- beasts whose bar is at 0: they are awake.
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
		elseif mood ~= bar.mood then
			bar.mood = mood
			ctx.Beasts.setMood(bar.id, mood)
		end
	end
	return awake
end

-- The bar of each beast the player of `session` carries.
function Meters.views(session: Session): { TripTypes.TripBeast }
	local views = {}
	local cargo = cargos[session]
	for _, bar in if cargo then cargo.bars else {} do
		table.insert(views, viewOf(bar))
	end
	return views
end

-- How much the player of `session` carries and whether any of it is restless now.
function Meters.load(session: Session): TripTypes.Load
	local weight, restless = 0, false
	local cargo = cargos[session]
	local now = Meters.now()
	for _, bar in if cargo then cargo.bars else {} do
		weight += BeastRegistry.get(bar.species).weight
		restless = restless or SleepRules.stateOf(SleepRules.meterAt(bar.state, now)) ~= "Asleep"
	end
	return { weight = weight, restless = restless }
end

return Meters
