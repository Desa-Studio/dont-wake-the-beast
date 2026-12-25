--!strict
-- CartControls: what the cart HUD reads and asks for: the player's cart, its cage, and taking it
-- out, parking it and repairing it (decision D77). It reads the state key `cart`, checks its
-- shape, and turns a press into a request; a refusal comes back through Refused. The three
-- requests share one lock, from the press until a moment after the answer: the button offers the
-- opposite once the cart changes, and the second tap of a double one would undo the first. An answer
-- that never comes does not lock them for good: after Requests.AnswerSeconds they may be pressed again.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Requests = require(ReplicatedStorage.Shared.Infra.Requests)
local CartRules = require(ReplicatedStorage.Shared.Rules.CartRules)
local CartTypes = require(ReplicatedStorage.Shared.Types.Cart)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type ClientContext = ClientContext.ClientContext
type Signal<T...> = Packages.Signal<T...>
type CartView = CartTypes.CartView

local SCOPE = "CartControls"
local MODES: { [string]: CartTypes.CartMode } =
	{ parked = "parked", out = "out", broken = "broken" }
table.freeze(MODES)

local changed: Signal<CartView?> = Signal.new()
local refused: Signal<string> = Signal.new()

local CartControls = {}

CartControls.name = "CartControls"

-- Fires with the player's cart as the server sent it, or nil when the player has none.
CartControls.Changed = changed
-- Fires with the code of the server's refusal of a request.
CartControls.Refused = refused

local ctx: ClientContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
local current: CartView? = nil
-- Seconds the requests stay locked after an answer: longer than a double tap takes.
local LOCK_SECONDS = 0.5
-- Until when the requests are locked, and how many were sent: only the last one's answer counts.
local lockedUntil = 0
local asked = 0

-- Whether `value` is a finite number of 0 or more (NaN compares false).
local function isAmount(value: unknown): boolean
	return type(value) == "number" and value >= 0 and value < math.huge
end

-- Whether `value` is a finite number above 0: what a share is taken of.
local function isPositive(value: unknown): boolean
	-- Reason: read as a number only once isAmount said it is one.
	return isAmount(value) and (value :: number) > 0
end

-- Whether `value` is a whole number of 1 or more.
local function isIndex(value: unknown): boolean
	-- Reason: read as a number only once isPositive said it is one.
	return isPositive(value) and (value :: number) % 1 == 0
end

-- Reads a cage that crossed the wire, or returns nil when it is not one.
local function cageOf(value: unknown): CartTypes.CageState?
	if type(value) ~= "table" then
		return nil
	end
	-- Reason: the value crossed the wire; each field is checked before it is kept.
	local fields = value :: { [string]: unknown }
	if not (isAmount(fields.value) and isAmount(fields.at) and isAmount(fields.rate)) then
		return nil
	end
	-- Reason: the three fields are finite numbers of 0 or more, checked above.
	return table.freeze({
		value = fields.value :: any,
		at = fields.at :: any,
		rate = fields.rate :: any,
	})
end

-- Reads a cart that crossed the wire, or returns nil when it is not a CartView.
local function viewOf(value: unknown): CartView?
	if type(value) ~= "table" then
		return nil
	end
	-- Reason: the value crossed the wire; each field is checked before it is kept.
	local fields = value :: { [string]: unknown }
	local mode = if type(fields.mode) == "string" then MODES[fields.mode] else nil
	local cage = cageOf(fields.cage)
	local repairAt = fields.repairAt
	local valid = mode ~= nil
		and cage ~= nil
		and isIndex(fields.index)
		and isIndex(fields.slots)
		and isPositive(fields.cageMax)
		and (repairAt == nil or isAmount(repairAt))
	if not valid then
		return nil
	end
	-- Reason: every field was checked above.
	return table.freeze({
		index = fields.index :: any,
		slots = fields.slots :: any,
		mode = mode :: any,
		cage = cage :: any,
		cageMax = fields.cageMax :: any,
		repairAt = repairAt :: any,
		isResting = fields.isResting == true,
	})
end

local function onCart(value: unknown)
	local view = if value == nil then nil else viewOf(value)
	if value ~= nil and view == nil then
		Log.warn(SCOPE, "ignored a cart state that is not a cart")
		return
	end
	current = view
	changed:Fire(view)
end

-- Sends `action` in a thread of its own, unless the lock is on, and fires Refused if the server
-- refuses it. The answer, a refusal too, lets go of the lock LOCK_SECONDS later; one that comes after
-- another request was sent, or once the buttons were back, says nothing.
local function ask(action: string)
	local clock = ctx.deps.clock or os.clock
	if clock() < lockedUntil then
		return
	end
	asked += 1
	local turn = asked
	local deadline = clock() + Requests.AnswerSeconds
	lockedUntil = deadline
	task.spawn(function()
		local result = ctx.NetClient.request(action)
		if turn ~= asked or clock() >= deadline then
			return
		end
		lockedUntil = clock() + LOCK_SECONDS
		if not result.ok then
			refused:Fire(result.code)
		end
	end)
end

-- Stores dependencies and creates state. Must not yield.
function CartControls.init(context: ClientContext)
	ctx = context
end

-- Follows the state key `cart`, starting from what already arrived.
function CartControls.start()
	local state = ctx.ClientState
	connections:Connect(state.changed("cart"), onCart)
	onCart(state.get("cart"))
end

-- The player's cart as the server last sent it, or nil without one.
function CartControls.view(): CartView?
	return current
end

-- The cage of the cart at `now`, server time, or nil without a cart.
function CartControls.cageAt(now: number): number?
	return if current then CartRules.cageAt(current.cage, now) else nil
end

-- Asks the server to take the cart out, hitched to the player.
function CartControls.takeOut()
	ask("CartTakeOut")
end

-- Asks the server to park the cart.
function CartControls.park()
	ask("CartPark")
end

-- Asks the server to repair the broken cart for coins.
function CartControls.repair()
	ask("CartRepair")
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.CartControlsController = CartControls

return controller
