--!strict
-- Collection: owns `profile.collection` and `profile.collectionClaimed`: the species and mutations a
-- player delivered and the rewards of the biomes they completed (decision D95). A skeleton until
-- R001-T088: it notes nothing, publishes nothing and does not answer ClaimCollectionReward yet.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local CollectionTypes = require(ReplicatedStorage.Shared.Types.Collection)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type Session = Context.Session

local noted: Packages.Signal<Session, string, CollectionTypes.Form> = Signal.new()

local Collection = {}

Collection.name = "Collection"

-- Fires with a species or a mutation the player did not have.
Collection.Noted = noted

-- Stores dependencies. Must not yield.
function Collection.init(_context: Context.ServerContext) end

function Collection.start() end

-- Whether the player of `session` has `speciesId` noted in any form; false without a profile.
function Collection.has(session: Session, speciesId: string): boolean
	local profile = session.profile
	return profile ~= nil and profile.collection[speciesId] ~= nil
end

-- Whether every species that is not Legendary is noted: nobody's is until R001-T088.
function Collection.isComplete(_session: Session): boolean
	return false
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.CollectionService = Collection

return service
