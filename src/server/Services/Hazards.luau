--!strict
-- Hazards: finds out, from where the server has each player, when someone carrying a beast runs
-- into a hazard of the map, and publishes it as Bumped. A skeleton until R001-T029 fills it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Signal<T...> = Packages.Signal<T...>

local bumped: Signal<Session, TripTypes.Hazard> = Signal.new()

local Hazards = {}

Hazards.name = "Hazards"

-- Fires when a player carrying a beast runs into a hazard, with the session and the hazard.
Hazards.Bumped = bumped

-- Stores dependencies and creates state. Must not yield. Nothing to store yet.
function Hazards.init(_context: ServerContext) end

-- Connects events and starts loops. Nothing to watch yet.
function Hazards.start() end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.HazardsService = Hazards

return service
