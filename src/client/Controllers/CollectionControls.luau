--!strict
-- CollectionControls: what the collection panel reads and asks for: the species and mutations the
-- player delivered and the reward of each biome (decision D95). A skeleton until R001-T094: the
-- collection never arrives and a claim asks for nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Collection = require(ReplicatedStorage.Shared.Types.Collection)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

-- What the player has until the server says otherwise.
local EMPTY: Collection.CollectionView = table.freeze({
	obtained = table.freeze({}) :: Collection.Obtained,
	claimed = table.freeze({}) :: { [string]: boolean },
})

local changed: Packages.Signal<> = Signal.new()
local claimed: Packages.Signal<string, number> = Signal.new()
local refused: Packages.Signal<string> = Signal.new()

local CollectionControls = {}

CollectionControls.name = "CollectionControls"

-- Fires when the collection of the player changed.
CollectionControls.Changed = changed
-- Fires with the biome and the coins its reward paid.
CollectionControls.Claimed = claimed
-- Fires with the code of the server's refusal of a claim.
CollectionControls.Refused = refused

-- Stores dependencies. Must not yield.
function CollectionControls.init(_context: ClientContext.ClientContext) end

function CollectionControls.start() end

-- Whether the server already sent the collection.
function CollectionControls.isLoaded(): boolean
	return false
end

-- What the player delivered and the rewards they collected.
function CollectionControls.view(): Collection.CollectionView
	return EMPTY
end

-- Asks the server for the reward of `biome`.
function CollectionControls.claim(_biome: string) end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.CollectionControlsController = CollectionControls

return controller
