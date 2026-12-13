--!strict
-- BiomeControls: what the biomes panel, the barrier hint and the Legendary announcement read and
-- ask for: the open biomes, buying one and the Legendary alive (decisions D78 and D81). Until
-- R001-T065 fills it, it is a skeleton: only Meadow is open and it asks for nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local BiomeTypes = require(ReplicatedStorage.Shared.Types.Biome)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type ClientContext = ClientContext.ClientContext
type Signal<T...> = Packages.Signal<T...>

-- The biome every player has open from the start.
local FIRST = BiomeTypes.Names[1]

local changed: Signal<> = Signal.new()
local legendaryChanged: Signal<BiomeTypes.LegendaryView?> = Signal.new()
local refused: Signal<string> = Signal.new()

local BiomeControls = {}

BiomeControls.name = "BiomeControls"

-- Fires when the open biomes changed.
BiomeControls.Changed = changed
-- Fires with the Legendary alive, or nil when there is none any more.
BiomeControls.LegendaryChanged = legendaryChanged
-- Fires with the code of the server's refusal of a purchase.
BiomeControls.Refused = refused

-- Stores dependencies and creates state. Must not yield.
function BiomeControls.init(_context: ClientContext) end

-- Connects events and starts loops.
function BiomeControls.start() end

-- The open biomes, Meadow first.
function BiomeControls.owned(): { string }
	return { FIRST }
end

-- Whether `biome` is open to the local player.
function BiomeControls.isOpen(biome: string): boolean
	return biome == FIRST
end

-- The Legendary alive, or nil while there is none.
function BiomeControls.legendary(): BiomeTypes.LegendaryView?
	return nil
end

-- Asks the server to open `biome` for coins.
function BiomeControls.buy(_biome: string) end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.BiomeControlsController = BiomeControls

return controller
