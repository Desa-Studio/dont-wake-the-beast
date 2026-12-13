--!strict
-- TripControls: what the trip HUD reads and asks for: the sleep bars of the cargo, the Calm and
-- its charges, Sprint and whom a Calm would help. A skeleton until R001-T031 fills it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)

type ClientContext = ClientContext.ClientContext
type Signal<T...> = Packages.Signal<T...>

local cargoChanged: Signal<{ TripTypes.TripBeast }> = Signal.new()
local calmChanged: Signal<TripTypes.CalmView?> = Signal.new()
local calmChargesChanged: Signal<number> = Signal.new()
local sprintChanged: Signal<boolean> = Signal.new()
local helpTargetChanged: Signal<number?> = Signal.new()

local TripControls = {}

TripControls.name = "TripControls"

-- Each fires with the new value when it changes.
TripControls.CargoChanged = cargoChanged
TripControls.CalmChanged = calmChanged
TripControls.CalmChargesChanged = calmChargesChanged
TripControls.SprintChanged = sprintChanged
TripControls.HelpTargetChanged = helpTargetChanged

-- Stores dependencies and creates state. Must not yield. Nothing to store yet.
function TripControls.init(_ctx: ClientContext) end

-- Connects events. Nothing to follow yet.
function TripControls.start() end

-- The sleep bar of each beast the local player carries.
function TripControls.cargo(): { TripTypes.TripBeast }
	return {}
end

-- How many Calm charges the local player has left.
function TripControls.calmCharges(): number
	return 0
end

-- The Calm in progress, or nil when there is none.
function TripControls.calm(): TripTypes.CalmView?
	return nil
end

-- Whether the local player is sprinting.
function TripControls.sprinting(): boolean
	return false
end

-- The UserId of the player a Calm would help, or nil when it would calm the local player.
function TripControls.helpTarget(): number?
	return nil
end

-- Asks the server for a Calm. Nothing to ask yet.
function TripControls.beginCalm() end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.TripControlsController = TripControls

return controller
