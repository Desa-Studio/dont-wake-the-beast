--!strict
-- Biomes: which biomes each player has open (decision D78). The only module that writes
-- `profile.biomes` and publishes the `biomes` key. Meadow is always open; another biome is open
-- once the profile bought it and this server has it. Answers BuyBiome, which charges for one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local BiomeRules = require(ReplicatedStorage.Shared.Rules.BiomeRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local Result = require(ReplicatedStorage.Shared.Types.Result)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Signal<T...> = Packages.Signal<T...>

local biomeOpened: Signal<Session, string> = Signal.new()

local Biomes = {}

Biomes.name = "Biomes"

-- Fires after `open` opened a biome, with the session and the biome.
Biomes.BiomeOpened = biomeOpened

local ctx: ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()

local function readyProfile(session: Session): Profile.Profile?
	return if session.state == "ready" then session.profile else nil
end

-- Tells the client of a ready `session` the biomes it has open.
local function publish(session: Session)
	if readyProfile(session) then
		ctx.PlayerStateSync.set(session, "biomes", Biomes.ownedOf(session))
	end
end

-- Sells `name` to the player of `session`: charges its price through Wallet and opens it. Returns
-- the biome; the refusal of BiomeRules.canBuy, and no change, when it cannot be bought.
local function buy(session: Session, name: string): Result.Result<string>
	local profile = readyProfile(session)
	if profile == nil then
		return Result.fail("not_ready")
	end
	local coins, available = ctx.Wallet.balanceOf(session), WorldLayout.biomes()
	local can, code = BiomeRules.canBuy(profile.biomes, name, coins, available)
	local price = BiomeRules.priceOf(name)
	if not can or price == nil then
		return Result.fail(code or "not_available")
	end
	-- From the payment to the biome nothing yields: no second request sees the coins gone and the
	-- biome still closed.
	local paid = ctx.Wallet.change(session, -price, "biome")
	if not paid.ok then
		return Result.fail(if paid.code == "insufficient" then "no_coins" else paid.code)
	end
	Biomes.open(session, name)
	return Result.ok(name)
end

-- Stores dependencies and creates state. Must not yield.
function Biomes.init(context: ServerContext)
	ctx = context
end

-- Publishes the open biomes of every session once it is ready, the ones already ready included,
-- and answers BuyBiome.
function Biomes.start()
	connections:Connect(ctx.PlayerSession.SessionReady, publish)
	for _, session in ctx.PlayerSession.all() do
		publish(session)
	end
	ctx.NetRouter.handle("BuyBiome", function(session: Session, args: Context.ActionArgs)
		return buy(session, args.name)
	end)
end

-- Whether `biome` is open to the player of `session`: Meadow always, another one when the profile
-- bought it and this server has it. False while the profile is not loaded.
function Biomes.isOpen(session: Session, biome: string): boolean
	local profile = readyProfile(session)
	return profile ~= nil and BiomeRules.isOpen(profile.biomes, biome, WorldLayout.biomes())
end

-- The biomes open to the player of `session`, in the order of the world.
function Biomes.ownedOf(session: Session): { string }
	local owned = {}
	for _, biome in WorldLayout.biomes() do
		if Biomes.isOpen(session, biome) then
			table.insert(owned, biome)
		end
	end
	return owned
end

-- Opens `biome` to the player of `session` without charging (BuyBiome after Wallet, DevTools):
-- adds it to the profile, publishes, fires BiomeOpened and asks for a save soon. Returns false,
-- and changes nothing, when it is open already, the server lacks it or the session is not ready.
function Biomes.open(session: Session, biome: string): boolean
	local profile = readyProfile(session)
	local exists = table.find(WorldLayout.biomes(), biome) ~= nil
	if profile == nil or not exists or Biomes.isOpen(session, biome) then
		return false
	end
	table.insert(profile.biomes, biome)
	publish(session)
	biomeOpened:Fire(session, biome)
	ctx.Persistence.saveSoon(session)
	return true
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.BiomesService = Biomes

return service
