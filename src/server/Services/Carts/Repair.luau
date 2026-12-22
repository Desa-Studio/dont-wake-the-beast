--!strict
-- Repair: brings a broken cart back with its cage full, on the plot of its owner or, for Instant
-- Repair, beside them wherever they are. Only Carts uses it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Log = require(ReplicatedStorage.Shared.Infra.Log)
local CartTypes = require(ReplicatedStorage.Shared.Types.Cart)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Body = require(script.Parent.Body)

type Session = Context.Session
type State = Body.State

-- What the repairs ask of Carts: the cart of a session, a new mode for it and a save soon.
export type Hooks = {
	read stateOf: (session: Session) -> State?,
	read setMode: (session: Session, state: State, mode: CartTypes.CartMode) -> (),
	read saveSoon: (session: Session) -> (),
}

local Repair = {}

local hooks: Hooks

-- Stores the hooks of Carts. Must not yield.
function Repair.init(cartHooks: Hooks)
	hooks = cartHooks
end

-- Makes the broken cart of `session` whole, hitched to its player if `isOut` and parked otherwise.
-- false when it is not broken.
local function mend(session: Session, isOut: boolean): boolean
	local state = hooks.stateOf(session)
	local profile = session.profile
	if state == nil or profile == nil or state.mode ~= "broken" then
		return false
	end
	state.cage = Body.cageOf(state, state.cageMax, 0)
	state.repairAt = nil
	profile.cartBroken = false
	local mode: CartTypes.CartMode = if isOut then "out" else "parked"
	local ok, failure = pcall(hooks.setMode, session, state, mode)
	if not ok then
		-- The cart is whole in the profile already, only its body or its news failed: it counts as
		-- repaired, or whoever paid would be told no and get it again.
		Log.count("Carts", "repair_failed")
		Log.warn("Carts", `the repaired cart of {session.userId} failed: {tostring(failure)}`)
		state.mode = mode
	end
	return true
end

-- Brings a broken cart back now: out behind its owner on their plot, parked there otherwise.
-- false when it is not broken.
function Repair.home(session: Session): boolean
	local isDone = mend(session, Body.onOwnPlot(session))
	if isDone then
		hooks.saveSoon(session)
	end
	return isDone
end

-- As `home`, but the cart comes out hitched wherever its owner is. It asks for no save: the receipt
-- that paid for it saves the repair and the purchase id together (decision D86).
function Repair.here(session: Session): boolean
	return mend(session, true)
end

return Repair
