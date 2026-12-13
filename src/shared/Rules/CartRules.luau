--!strict
-- CartRules: which cart a player pulls, its slots and cage, the weight of its load and the cage
-- as a function of time (decision D77). Every instant is server time and arrives as `now`.
local Carts = require(script.Parent.Parent.Config.Carts)
local CartTypes = require(script.Parent.Parent.Types.Cart)
local BeastRegistry = require(script.Parent.BeastRegistry)
local UpgradeRules = require(script.Parent.UpgradeRules)

type CartRow = Carts.CartRow
type CageState = CartTypes.CageState

local CartRules = {}

local function isFinite(value: number): boolean
	return value == value and value ~= math.huge and value ~= -math.huge
end

-- Throws unless `value` is a finite number of 0 or more.
local function checkAmount(value: number, what: string, caller: string)
	if not (isFinite(value) and value >= 0) then
		error(`CartRules.{caller}: {what} must be a finite number of 0 or more, got {value}`, 3)
	end
end

-- Throws unless `value` is a whole number of 0 or more.
local function checkCount(value: number, what: string, caller: string)
	if not (isFinite(value) and value >= 0 and value % 1 == 0) then
		error(`CartRules.{caller}: {what} must be a whole number of 0 or more, got {value}`, 3)
	end
end

-- Throws unless `now` is a finite moment.
local function checkMoment(now: number, caller: string)
	if not isFinite(now) then
		error(`CartRules.{caller}: now must be a finite number, got {now}`, 3)
	end
end

local function make(value: number, at: number, rate: number): CageState
	return table.freeze({ value = value, at = at, rate = rate })
end

-- The number of the cart a player with `carts` carts pulls: the last row of Config.Carts past the
-- table, 0 without a cart. Throws unless `carts` is a whole number of 0 or more.
function CartRules.indexFor(carts: number): number
	checkCount(carts, "carts", "indexFor")
	return math.min(carts, #Carts.Carts)
end

-- The cart a player with `carts` carts pulls (the most advanced one), or nil without a cart.
function CartRules.cartFor(carts: number): CartRow?
	checkCount(carts, "carts", "cartFor")
	local index = math.min(carts, #Carts.Carts)
	return if index > 0 then Carts.Carts[index] else nil
end

-- The life of the cage of `row` with the Cage upgrade at `cageLevel`.
function CartRules.cageMax(row: CartRow, cageLevel: number): number
	return row.Cage + UpgradeRules.effect("Cage", cageLevel)
end

-- How much a load of `weight` counts while it rides in a cart.
function CartRules.loadWeight(weight: number): number
	checkAmount(weight, "weight", "loadWeight")
	return weight * Carts.WeightFactor
end

-- How much faster the other sleep bars of the cart drain with `awake` beasts awake in it: once,
-- however many are awake.
function CartRules.drainFactor(awake: number): number
	checkCount(awake, "awake", "drainFactor")
	return if awake >= 1 then Carts.AwakeDrainFactor else 1
end

-- What the awake beasts of `awakeSpecies` take from the cage each second: the sum of their
-- cageDamage. Throws for a species the game lacks.
function CartRules.cageRate(awakeSpecies: { string }): number
	local rate = 0
	for _, id in awakeSpecies do
		rate += BeastRegistry.get(id).cageDamage
	end
	return rate
end

-- A cage holding `value` at `now` that loses `rate` points per second.
function CartRules.cageStart(value: number, now: number, rate: number): CageState
	checkAmount(value, "value", "cageStart")
	checkMoment(now, "cageStart")
	checkAmount(rate, "rate", "cageStart")
	return make(value, now, rate)
end

-- The cage at `now`, never below 0. A moment before `state.at` (a client behind the server)
-- reads `state.value`.
function CartRules.cageAt(state: CageState, now: number): number
	local elapsed = math.max(0, now - state.at)
	return math.max(0, state.value - state.rate * elapsed)
end

-- The cage losing `rate` from `now`, from what it holds at `now`. The same rate returns the same
-- state.
function CartRules.cageSet(state: CageState, now: number, rate: number): CageState
	checkMoment(now, "cageSet")
	checkAmount(rate, "rate", "cageSet")
	if state.rate == rate then
		return state
	end
	return make(CartRules.cageAt(state, now), now, rate)
end

-- The moment the cage reaches 0: `state.at` for a cage already empty, math.huge while a cage
-- with life left loses nothing.
function CartRules.emptyAt(state: CageState): number
	if state.value <= 0 then
		return state.at
	end
	if state.rate <= 0 then
		return math.huge
	end
	return state.at + state.value / state.rate
end

-- When a broken cart comes back for an owner who reached their plot at `arrivedAt`.
function CartRules.repairAt(arrivedAt: number): number
	return arrivedAt + Carts.RespawnSeconds
end

return CartRules
