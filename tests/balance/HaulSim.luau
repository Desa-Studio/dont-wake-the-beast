--!strict
-- HaulSim: one trip with the cart, tick by tick, on the real map, rules and Config: the potholes and
-- the mud on the way, the wild beasts, the weight, the bar of each beast, Calm and the cage. HuntSim
-- counts none of that. The player is no expert: it walks straight home without Sprint, dodges
-- nothing but the rocks and takes a while to use Calm once a bar turns red (task R001-T089).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Carts = require(ReplicatedStorage.Shared.Config.Carts)
local Movement = require(ReplicatedStorage.Shared.Config.Movement)
local Trip = require(ReplicatedStorage.Shared.Config.Trip)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local CartRules = require(ReplicatedStorage.Shared.Rules.CartRules)
local HaulRules = require(ReplicatedStorage.Shared.Rules.HaulRules)
local HazardRules = require(ReplicatedStorage.Shared.Rules.HazardRules)
local MovementRules = require(ReplicatedStorage.Shared.Rules.MovementRules)
local PatrolRules = require(ReplicatedStorage.Shared.Rules.PatrolRules)
local SizeRules = require(ReplicatedStorage.Shared.Rules.SizeRules)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local WakeRules = require(ReplicatedStorage.Shared.Rules.WakeRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ZoneRules = require(ReplicatedStorage.Shared.Rules.ZoneRules)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local HaulMap = require(script.Parent.HaulMap)
local HaulPick = require(script.Parent.HaulPick)
local SimState = require(script.Parent.SimState)

type Point = WorldLayout.Point
type Sleeper = HaulMap.Sleeper

export type Player = HaulPick.Player
-- How the trip ended: whether the cage got home, how many beasts it left with, how many of them were
-- still asleep on arrival, what they all make per second and how long it took. An awake beast that
-- gets home goes into the pen after a Calm, whose charges the delivery zone fills (decision D77).
export type Result = {
	read arrived: boolean,
	read beasts: number,
	read asleep: number,
	read coinsPerSecond: number,
	read seconds: number,
}

type Bar = { read beast: Sleeper, read rate: number, value: number }
type Haul = {
	read player: Player,
	read hazards: HaulMap.Hazards,
	read suspension: number,
	at: Point,
	now: number,
	bars: { Bar },
	cage: number,
	charges: number,
	-- When the bar that a Calm raises turned red; nil while it is not.
	redSince: number?,
	ramAgainAt: number,
}

-- How often the trip is looked at, as Services/Trip does.
local TICK = 0.2
-- What the player takes to see a red bar, stop and press Calm.
local REACT_SECONDS = 2

local HaulSim = {}

-- Takes from every bar what `hazard` takes.
local function bump(haul: Haul, hazard: TripTypes.Hazard)
	local loss = HazardRules.loss(hazard, false, haul.suspension)
	for _, bar in haul.bars do
		bar.value = math.max(0, bar.value - loss)
	end
end

-- Rams the player when a wild beast is in reach and none rammed it just before.
local function ram(haul: Haul)
	if haul.now < haul.ramAgainAt or #haul.bars == 0 then
		return
	end
	for _, patrol in haul.hazards.patrols do
		local center, config = patrol.center, patrol.config
		-- They only move along x: far from a patrol along z, there is nothing to work out.
		if math.abs(center.z - haul.at.z) > Trip.RamReach then
			continue
		end
		local beast =
			PatrolRules.positionAt(center, config.Length, config.Seconds, patrol.phase, haul.now)
		if PatrolRules.inReach(beast, haul.at, Trip.RamReach) then
			haul.ramAgainAt = haul.now + Trip.RamCooldownSeconds
			bump(haul, "ram")
			return
		end
	end
end

-- One tick: the wild beasts, the bars, unless a Calm holds them, and what the awake beasts take from
-- the cage. False when the cage broke.
local function tick(haul: Haul, held: boolean): boolean
	haul.now += TICK
	ram(haul)
	local awake: { string } = {}
	for _, bar in haul.bars do
		if bar.value <= 0 then
			table.insert(awake, bar.beast.species)
		end
	end
	if not held then
		local factor = CartRules.drainFactor(#awake)
		for _, bar in haul.bars do
			bar.value = math.max(0, bar.value - bar.rate * factor * TICK)
		end
	end
	haul.cage -= CartRules.cageRate(awake) * TICK
	return haul.cage > 0
end

-- Stands still for `seconds`. False when the cage broke.
local function wait(haul: Haul, seconds: number, held: boolean): boolean
	local stop = haul.now + seconds
	while haul.now < stop do
		if not tick(haul, held) then
			return false
		end
	end
	return true
end

-- The bar that a Calm raises, as in the game.
local function calmedOf(haul: Haul): Bar?
	local best: Bar?, least = nil, math.huge
	for _, bar in haul.bars do
		local turn = WakeRules.turnOf(bar.value, bar.value / bar.rate)
		if turn < least then
			best, least = bar, turn
		end
	end
	return best
end

-- Uses a Calm once the bar that it raises has been red for a while. False when the cage broke.
local function calm(haul: Haul): boolean
	local low = calmedOf(haul)
	if low == nil or low.value > Trip.RestlessAt then
		haul.redSince = nil
		return true
	end
	local since = haul.redSince or haul.now
	haul.redSince = since
	if haul.charges < 1 or haul.now - since < REACT_SECONDS then
		return true
	end
	if not wait(haul, Trip.CalmSeconds, true) then
		return false
	end
	low.value = math.min(Trip.SleepMax, low.value + Trip.CalmGain)
	haul.charges -= 1
	haul.redSince = nil
	return true
end

-- The studs per second of the player where it is, with what its cart holds.
local function paceOf(haul: Haul): number
	local weight, restless, mud = 0, false, false
	for _, bar in haul.bars do
		weight += SizeRules.weight(bar.beast.species, bar.beast.size)
		restless = restless or bar.value <= Trip.RestlessAt
	end
	for _, pool in haul.hazards.mud do
		local isNear = math.abs(haul.at.z - pool.center.z) <= pool.size.z / 2
		mud = mud or (isNear and WorldLayout.inRectangle(haul.at, pool.center, pool.size))
	end
	return Movement.BaseWalkSpeed
		* MovementRules.walkFactor({
			speed = haul.player.speed,
			weight = CartRules.loadWeight(weight),
			sprinting = false,
			restless = restless,
			mud = mud,
		})
end

-- Takes from the bars what the potholes between `from` and `to` take.
local function crossPotholes(haul: Haul, from: Point, to: Point)
	if #haul.bars == 0 then
		return
	end
	for _, row in haul.hazards.rows do
		local isPast = math.max(from.z, to.z) < row.far or math.min(from.z, to.z) > row.near
		if not isPast then
			for _ in ZoneRules.entered(from, to, row.zones) do
				bump(haul, "pothole")
			end
		end
	end
end

-- Takes one step to `point`, over the potholes in the way. True once there.
local function step(haul: Haul, point: Point): boolean
	local from, left = haul.at, SimState.distance(haul.at, point)
	local share = math.min(1, paceOf(haul) * TICK / math.max(left, TICK))
	local to = { x = from.x + (point.x - from.x) * share, z = from.z + (point.z - from.z) * share }
	crossPotholes(haul, from, to)
	haul.at = to
	return share == 1
end

-- Walks to `point`, using Calm on the way. False when the cage broke.
local function walk(haul: Haul, point: Point): boolean
	local isThere = false
	while not isThere do
		if not calm(haul) then
			return false
		end
		isThere = step(haul, point)
		if not tick(haul, false) then
			return false
		end
	end
	return true
end

-- The cart with `slots` slots.
local function cartOf(slots: number): Carts.CartRow
	for _, row in Carts.Carts do
		if row.Slots == slots then
			return row
		end
	end
	error(`no cart has {slots} slots`)
end

-- Captures `spawn`, right beside the player. False when the cage broke.
local function capture(haul: Haul, spawn: Sleeper): boolean
	if not wait(haul, Trip.CaptureHoldSeconds, false) then
		return false
	end
	local softGrip = UpgradeRules.effect("SoftGrip", haul.player.levels.SoftGrip)
	local rate = SleepRules.rateFor(BeastRegistry.get(spawn.species).sleepDrain, softGrip)
	table.insert(haul.bars, { beast = spawn, rate = rate, value = Trip.SleepMax })
	return true
end

-- How the trip of `haul`, which began at `startedAt` for `count` beasts, ended.
local function resultOf(haul: Haul, startedAt: number, count: number, arrived: boolean): Result
	local asleep, coins = 0, 0
	for _, bar in haul.bars do
		asleep += if bar.value > 0 then 1 else 0
		coins += HaulPick.coinsOf(bar.beast)
	end
	local calming = (#haul.bars - asleep) * Trip.CalmSeconds
	return {
		arrived = arrived,
		beasts = count,
		asleep = if arrived then asleep else 0,
		coinsPerSecond = if arrived then coins else 0,
		seconds = haul.now - startedAt + if arrived then calming else 0,
	}
end

-- `player` in its delivery zone, about to set out in the map of `seed`.
local function setOut(player: Player, seed: number): Haul
	return {
		player = player,
		hazards = HaulMap.hazards(seed),
		suspension = UpgradeRules.effect("Suspension", player.levels.Suspension),
		at = WorldLayout.plot(player.plot).delivery.center,
		-- Each map finds the wild beasts at another point of their patrol.
		now = seed * 1.7,
		bars = {},
		cage = CartRules.cageMax(cartOf(player.slots), player.levels.Cage),
		charges = if player.calms then UpgradeRules.calmCharges(player.levels.CalmKit) else 0,
		redSince = nil,
		ramAgainAt = 0,
	}
end

-- Plays the trip of `player` for `spawns` in the map of `seed`: from its delivery zone to each beast,
-- in order, and home.
function HaulSim.run(player: Player, seed: number, spawns: { Sleeper }): Result
	local haul = setOut(player, seed)
	local home, startedAt = haul.at, haul.now
	for _, spawn in spawns do
		if not (walk(haul, spawn.point) and capture(haul, spawn)) then
			return resultOf(haul, startedAt, #spawns, false)
		end
	end
	return resultOf(haul, startedAt, #spawns, walk(haul, home))
end

-- What the mark reads of `haul`, as UI/World/WeightIndicator puts it together in the game.
local function readOf(haul: Haul, home: Point): HaulRules.Haul
	local riders = {}
	for _, bar in haul.bars do
		local beast = bar.beast
		table.insert(riders, { species = beast.species, size = beast.size, sleep = bar.value })
	end
	return {
		home = home,
		speed = haul.player.speed,
		inCart = true,
		riders = riders,
		calms = haul.charges,
		cage = haul.cage,
		softGrip = UpgradeRules.effect("SoftGrip", haul.player.levels.SoftGrip),
		suspension = haul.suspension,
	}
end

-- Plays the trip of a player who fills its cart by the marks alone: it goes for the beasts of `wish`
-- whose mark is one of `marks` now, looks at the mark again beside each one, and heads home once the
-- cart is full or no beast on the way has such a mark.
function HaulSim.fill(
	player: Player,
	seed: number,
	wish: HaulPick.Wish,
	marks: HaulPick.Marks
): Result
	local haul = setOut(player, seed)
	local home, startedAt = haul.at, haul.now
	local left = table.clone(HaulMap.beasts(seed, wish.biome))
	while #haul.bars < wish.count do
		local next = HaulPick.next(readOf(haul, home), left, {
			count = wish.count - #haul.bars,
			rarest = wish.rarest,
			marks = marks,
			-- With a beast on board it never turns back.
			from = if #haul.bars > 0 then haul.at.z else -math.huge,
		})
		if next == nil then
			break
		end
		table.remove(left, table.find(left, next))
		if not walk(haul, next.point) then
			return resultOf(haul, startedAt, #haul.bars, false)
		end
		if marks[HaulPick.markOf(readOf(haul, home), next)] and not capture(haul, next) then
			return resultOf(haul, startedAt, #haul.bars, false)
		end
	end
	return resultOf(haul, startedAt, #haul.bars, walk(haul, home))
end

return HaulSim
