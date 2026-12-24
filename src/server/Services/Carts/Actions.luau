--!strict
-- Actions: the handlers of CartTakeOut, CartPark and CartRepair, with their refusals in the order
-- of the table of the network (plan of sprint 5). Only Carts uses it: every change of a cart goes
-- through the hooks Carts gives.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CartsConfig = require(ReplicatedStorage.Shared.Config.Carts)
local CartTypes = require(ReplicatedStorage.Shared.Types.Cart)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local Body = require(script.Parent.Body)

type ActionArgs = Context.ActionArgs
type ActionResult = Context.ActionResult
type ServerContext = Context.ServerContext
type Session = Context.Session
type State = Body.State

-- What the handlers ask of Carts: the cart of a session, a new mode for it and its repair.
export type Hooks = {
	read stateOf: (session: Session) -> State?,
	read setMode: (session: Session, state: State, mode: CartTypes.CartMode) -> (),
	read repair: (session: Session) -> boolean,
}

local Actions = {}

local ctx: ServerContext
local hooks: Hooks

-- Stores the context and the hooks of Carts. Must not yield.
function Actions.init(context: ServerContext, cartHooks: Hooks)
	ctx = context
	hooks = cartHooks
end

-- The cart of `session` when it may be moved now, or why not.
local function movable(session: Session): (State?, string?)
	local state = hooks.stateOf(session)
	if session.state ~= "ready" or session.profile == nil then
		return nil, "not_ready"
	elseif state == nil then
		return nil, "no_cart"
	elseif state.mode == "broken" then
		return nil, "broken"
	elseif #ctx.Trip.cargoOf(session) > 0 then
		return nil, "carrying"
	elseif not Body.onOwnPlot(session) then
		return nil, "too_far"
	end
	return state, nil
end

-- The handler of CartTakeOut or CartPark: the cart to `mode`, on the own plot, with nothing
-- loaded. A cart already there answers ok, and stays there if it was only waiting for its owner.
function Actions.mover(mode: CartTypes.CartMode): Context.ActionHandler
	return function(session: Session, _args: ActionArgs): ActionResult
		local state, code = movable(session)
		if state == nil then
			return Result.fail(code or "not_ready")
		end
		if state.mode ~= mode or state.isResting then
			hooks.setMode(session, state, mode)
		end
		return Result.ok(true)
	end
end

-- The handler of CartRepair: pays RepairPrice on the own plot and brings the broken cart back.
function Actions.repair(session: Session, _args: ActionArgs): ActionResult
	local state = hooks.stateOf(session)
	if session.state ~= "ready" or session.profile == nil then
		return Result.fail("not_ready")
	elseif state == nil then
		return Result.fail("no_cart")
	elseif state.mode ~= "broken" then
		return Result.fail("not_broken")
	elseif not Body.onOwnPlot(session) then
		return Result.fail("too_far")
	end
	-- From the payment to the repair nothing yields: a second request sees the cart whole.
	local price = CartsConfig.Carts[state.index].RepairPrice
	local paid = ctx.Wallet.change(session, -price, "repair")
	if not paid.ok then
		return Result.fail(if paid.code == "insufficient" then "no_coins" else paid.code)
	end
	hooks.repair(session)
	return Result.ok(true)
end

return Actions
