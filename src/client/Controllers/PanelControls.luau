--!strict
-- PanelControls: which panel of the pen is open, at most one at a time. Until R001-T042 fills
-- it, it is a skeleton: no panel opens.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type ClientContext = ClientContext.ClientContext
type PanelName = ClientContext.PanelName
type Signal<T...> = Packages.Signal<T...>

local changed: Signal<PanelName?> = Signal.new()

local PanelControls = {}

PanelControls.name = "PanelControls"

-- Fires with the panel that is open now, or nil when none is.
PanelControls.Changed = changed

-- Stores dependencies and creates state. Must not yield.
function PanelControls.init(_context: ClientContext) end

-- Connects events and starts loops.
function PanelControls.start() end

-- Opens panel `name`, closing the one that was open.
function PanelControls.open(_name: PanelName) end

-- Closes the panel that is open, if any.
function PanelControls.close() end

-- The panel that is open, or nil when none is.
function PanelControls.current(): PanelName?
	return nil
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.PanelControlsController = PanelControls

return controller
