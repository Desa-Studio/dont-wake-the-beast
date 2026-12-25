--!strict
-- Body: the state of each player's cart, its cage and view, and where its body stands in the world
-- as its mode says: none while broken, hitched behind its owner while out, on the own plot while
-- parked (decision D77). Only Carts uses it; Rig builds and moves the body.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CartsConfig = require(ReplicatedStorage.Shared.Config.Carts)
local CartRules = require(ReplicatedStorage.Shared.Rules.CartRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local CartTypes = require(ReplicatedStorage.Shared.Types.Cart)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Rig = require(script.Parent.Rig)

type ServerContext = Context.ServerContext
type Session = Context.Session

-- The cart of one session: its row, mode and cage, when a broken one comes back, what its model
-- shows and its body in the world, where the server has one.
export type State = {
	index: number,
	mode: CartTypes.CartMode,
	cage: CartTypes.CageState,
	cageMax: number,
	repairAt: number?,
	restless: boolean,
	awake: boolean,
	-- Whether it was out and waits parked while its owner trains: then it goes back to them by itself.
	isResting: boolean,
	rig: Rig.Rig?,
}

local FOLDER_NAME = "Carts"
-- The model World/Map builds under the root of the world.
local MAP_NAME = "World"
-- The top of the ground of a plot, as of all the map: a parked cart rests on it.
local GROUND_TOP = 0

local Body = {}

local ctx: ServerContext
-- Where the bodies of the carts go; nil where the server has no world.
local folder: Folder? = nil

-- Stores the context and makes the folder of the carts where the server has a world; `trove`
-- takes it away. Must not yield.
function Body.init(context: ServerContext, trove: Packages.Trove)
	ctx = context
	local root = context.deps.worldRoot
	if root then
		local made = Instance.new("Folder")
		made.Name = FOLDER_NAME
		made.Parent = root
		trove:Add(made)
		folder = made
	end
end

-- The time every cage is measured on: the clock the clients share (decision D53).
function Body.now(): number
	local serverTime = ctx.deps.serverTime
	return if serverTime then serverTime() else ctx.deps.clock()
end

-- The life of the cage of cart `index` with the Cage level of `session`.
function Body.maxOf(session: Session, index: number): number
	return CartRules.cageMax(CartsConfig.Carts[index], ctx.Upgrades.levelOf(session, "Cage"))
end

-- A cage holding `value`, never above the maximum of `state`, losing `rate` from now. CartRules
-- does not clamp: a lower maximum after a rebirth must not leave a cage above it.
function Body.cageOf(state: State, value: number, rate: number): CartTypes.CageState
	return CartRules.cageStart(math.min(value, state.cageMax), Body.now(), rate)
end

-- The number of the cart the rebirths of `session` give, 0 without one (or in a spec that boots
-- without Rebirth).
function Body.indexOf(session: Session): number
	local rebirth: Context.RebirthService? = ctx.Rebirth
	return CartRules.indexFor(if rebirth then rebirth.cartsOf(session) else 0)
end

-- Cart `index` of `session` as a session that just got ready finds it: broken, counting down at
-- once because its player appears on their plot, or out with its cage full. It has no body yet.
function Body.fresh(session: Session, index: number, broken: boolean): State
	local now = Body.now()
	local state: State = {
		index = index,
		mode = if broken then "broken" else "out",
		cage = CartRules.cageStart(0, now, 0),
		cageMax = Body.maxOf(session, index),
		repairAt = if broken then CartRules.repairAt(now) else nil,
		restless = false,
		awake = false,
		isResting = false,
		rig = nil,
	}
	if not broken then
		state.cage = Body.cageOf(state, state.cageMax, 0)
	end
	return state
end

-- The cart of `state` as its owner's client sees it: state key `cart`.
function Body.viewOf(state: State): CartTypes.CartView
	return {
		index = state.index,
		slots = CartsConfig.Carts[state.index].Slots,
		mode = state.mode,
		cage = state.cage,
		cageMax = state.cageMax,
		repairAt = state.repairAt,
		isResting = state.isResting,
	}
end

-- Whether the player of `session` stands inside their own plot, as the server sees them.
function Body.onOwnPlot(session: Session): boolean
	local position = ctx.Movement.positionOf(session)
	return position ~= nil and ctx.World.isInOwnPlot(session, position)
end

-- Whether the player of `session` is so far from their treadmill that the cart of `state`, which comes out
-- behind them, lands off it.
function Body.isOffTreadmill(session: Session, state: State): boolean
	local position, index, rig =
		ctx.Movement.positionOf(session), ctx.World.plotOf(session), state.rig
	if position == nil or index == nil or rig == nil then
		return false
	end
	local plot = WorldLayout.plot(index)
	local behind = CartsConfig.HitchLength + rig.body.Size.Z + CartsConfig.TreadmillClear
	local reach = 2 * behind
	local size = { x = plot.treadmillSize.x + reach, z = plot.treadmillSize.z + reach }
	return not WorldLayout.inRectangle({ x = position.X, z = position.Z }, plot.treadmill, size)
end

-- Where the cart of `session` stands parked: its spot on the own plot, resting on the ground.
local function parkedAt(session: Session, rig: Rig.Rig): CFrame
	local plot = ctx.World.plotOf(session)
	if plot == nil then
		return rig.body.CFrame
	end
	local spot = WorldLayout.plot(plot).cart
	return CFrame.new(spot.x, GROUND_TOP + rig.body.Size.Y / 2, spot.z)
end

-- Takes the body of `state` out of the world, if it has one.
function Body.drop(state: State)
	local rig = state.rig
	if rig then
		Rig.destroy(rig)
		state.rig = nil
	end
end

-- Puts the body of the cart of `session` where its mode says, and builds it again for another row.
function Body.place(session: Session, state: State)
	if folder == nil or state.mode == "broken" then
		Body.drop(state)
		return
	end
	local rig = state.rig
	if rig == nil or rig.model:GetAttribute("Index") ~= state.index then
		Body.drop(state)
		rig = Rig.build(state.index, session.userId, folder)
		state.rig = rig
	end
	assert(rig, "Carts: the body was just built")
	local character = session.player.Character
	if state.mode == "out" and character and character:FindFirstChild("HumanoidRootPart") then
		local root = ctx.deps.worldRoot
		Rig.hitch(rig, character, if root then root:FindFirstChild(MAP_NAME) else nil)
	elseif state.mode == "parked" then
		Rig.park(rig, parkedAt(session, rig))
	end
	Rig.setFlags(rig, state.mode, state.restless, state.awake)
	Rig.setCage(rig, state.cage, state.cageMax)
end

-- Shows on the body of `state` the life of its cage.
function Body.showCage(state: State)
	local rig = state.rig
	if rig then
		Rig.setCage(rig, state.cage, state.cageMax)
	end
end

-- Shows on the body of `state` its mode and whether anything in it is restless or awake.
function Body.showFlags(state: State)
	local rig = state.rig
	if rig then
		Rig.setFlags(rig, state.mode, state.restless, state.awake)
	end
end

return Body
