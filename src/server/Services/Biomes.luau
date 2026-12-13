--!strict
-- Biomes: which biomes each player has open (decision D78). The only module that writes
-- `profile.biomes` and publishes the `biomes` key. Meadow is always open; another biome is open
-- once the profile bought it. BuyBiome, the action that charges for one, is R001-T065's.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local BiomesConfig = require(ReplicatedStorage.Shared.Config.Biomes)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Signal<T...> = Packages.Signal<T...>

-- The biome every player has open from the start: the first of the order.
local FIRST = WorldConfig.BiomeOrder[1]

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

-- Stores dependencies and creates state. Must not yield.
function Biomes.init(context: ServerContext)
	ctx = context
end

-- Publishes the open biomes of every session once it is ready, the ones already ready included.
function Biomes.start()
	connections:Connect(ctx.PlayerSession.SessionReady, publish)
	for _, session in ctx.PlayerSession.all() do
		publish(session)
	end
end

-- Whether `biome` is open to the player of `session`: Meadow always, another one when the profile
-- bought it. False while the profile is not loaded.
function Biomes.isOpen(session: Session, biome: string): boolean
	local profile = readyProfile(session)
	if profile == nil then
		return false
	end
	return biome == FIRST or table.find(profile.biomes, biome) ~= nil
end

-- The biomes open to the player of `session`, in the order of Config/World.BiomeOrder.
function Biomes.ownedOf(session: Session): { string }
	local owned = {}
	for _, biome in WorldConfig.BiomeOrder do
		if Biomes.isOpen(session, biome) then
			table.insert(owned, biome)
		end
	end
	return owned
end

-- Opens `biome` to the player of `session` without charging (BuyBiome after Wallet, DevTools):
-- adds it to the profile, publishes, fires BiomeOpened and asks for a save soon. Returns false,
-- and changes nothing, when it is open already, Config/Biomes lacks it or the session is not ready.
function Biomes.open(session: Session, biome: string): boolean
	local profile = readyProfile(session)
	if profile == nil or BiomesConfig[biome] == nil or Biomes.isOpen(session, biome) then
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
