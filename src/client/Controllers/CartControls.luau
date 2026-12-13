--!strict
-- CartControls: what the cart HUD reads and asks for: the player's cart, its cage, and taking it
-- out, parking it and repairing it (decision D77). Until R001-T064 fills it, it is a skeleton: it
-- reads nothing and asks for nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local CartTypes = require(ReplicatedStorage.Shared.Types.Cart)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type ClientContext = ClientContext.ClientContext
type Signal<T...> = Packages.Signal<T...>

local changed: Signal<CartTypes.CartView?> = Signal.new()
local refused: Signal<string> = Signal.new()

local CartControls = {}

CartControls.name = "CartControls"

-- Fires with the player's cart as the server sent it, or nil when the player has none.
CartControls.Changed = changed
-- Fires with the code of the server's refusal of a request.
CartControls.Refused = refused

-- Stores dependencies and creates state. Must not yield.
function CartControls.init(_context: ClientContext) end

-- Connects events and starts loops.
function CartControls.start() end

-- The player's cart as the server last sent it, or nil without one.
function CartControls.view(): CartTypes.CartView?
	return nil
end

-- The cage of the cart at `now`, server time, or nil without a cart.
function CartControls.cageAt(_now: number): number?
	return nil
end

-- Asks the server to take the cart out, hitched to the player.
function CartControls.takeOut() end

-- Asks the server to park the cart.
function CartControls.park() end

-- Asks the server to repair the broken cart for coins.
function CartControls.repair() end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.CartControlsController = CartControls

return controller
