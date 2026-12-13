--!strict
-- Wallet: the only module that changes a player's coins (guide, "Datos y compras", 5). A change
-- never leaves a negative balance and is published as CoinsChanged. It does not save: whoever
-- changes the coins decides whether the change is worth a save of its own.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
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

local ctx: ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()

-- Tells the client of `session` its balance.
local function publish(session: Session)
	local profile = session.profile
	if session.state == "ready" and profile then
		ctx.PlayerStateSync.set(session, "coins", profile.coins)
	end
end

-- Stores dependencies and creates state. Must not yield.
function Wallet.init(context: ServerContext)
	ctx = context
end

-- Publishes the balance of every session once it is ready, the ones already ready included.
function Wallet.start()
	connections:Connect(ctx.PlayerSession.SessionReady, publish)
	for _, session in ctx.PlayerSession.all() do
		publish(session)
	end
end

-- The balance of the player of `session`; 0 while the profile is not loaded.
function Wallet.balanceOf(session: Session): number
	local profile = session.profile
	return if profile then profile.coins else 0
end

-- Adds `delta` coins to the balance of `session` for `reason`, publishes it, fires CoinsChanged
-- and returns the new balance. Fails with not_ready for a session that is not ready, and with
-- insufficient, changing nothing, when the balance would go below 0. Throws on a delta that is
-- not a whole number: every price and every collect is one, so anything else is a bug.
function Wallet.change(session: Session, delta: number, reason: Economy.CoinReason): Result<number>
	if not (delta % 1 == 0) then
		error(`Wallet.change: the delta must be a whole number, got {delta}`, 2)
	end
	local profile = session.profile
	if session.state ~= "ready" or profile == nil then
		return Result.fail("not_ready")
	end
	local balance = profile.coins + delta
	if balance < 0 then
		return Result.fail("insufficient")
	end
	profile.coins = balance
	publish(session)
	coinsChanged:Fire(session, delta, reason, balance)
	return Result.ok(balance)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.WalletService = Wallet

return service
