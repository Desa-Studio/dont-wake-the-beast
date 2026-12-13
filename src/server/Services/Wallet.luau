--!strict
-- Wallet: the only module that changes a player's coins (guide, "Datos y compras", 5). It
-- publishes each change as CoinsChanged. Until R001-T037 fills it, it is a skeleton: every
-- player has 0 coins and no change goes through.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Result = require(ReplicatedStorage.Shared.Types.Result)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Result<T> = Result.Result<T>
type Signal<T...> = Packages.Signal<T...>

local coinsChanged: Signal<Session, number, Economy.CoinReason, number> = Signal.new()

local Wallet = {}

Wallet.name = "Wallet"

-- Fires after each change with the delta, its reason and the new balance.
Wallet.CoinsChanged = coinsChanged

-- Stores dependencies and creates state. Must not yield.
function Wallet.init(_context: ServerContext) end

-- Connects events and starts loops.
function Wallet.start() end

-- The balance of the player of `session`.
function Wallet.balanceOf(_session: Session): number
	return 0
end

-- Adds `delta` coins to the balance of `session` for `reason` and returns the new balance.
function Wallet.change(
	_session: Session,
	_delta: number,
	_reason: Economy.CoinReason
): Result<number>
	return Result.fail("not_ready")
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.WalletService = Wallet

return service
