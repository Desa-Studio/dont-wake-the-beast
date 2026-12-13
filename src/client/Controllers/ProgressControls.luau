--!strict
-- ProgressControls: what the progress HUD and the rebirth panel read and ask for, the Speed, the
-- training, the Energy Drink and the rebirths. Until R001-T055 fills it, it is a skeleton: it
-- reads nothing and asks for nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Progress = require(ReplicatedStorage.Shared.Types.Progress)

type ClientContext = ClientContext.ClientContext
type Signal<T...> = Packages.Signal<T...>

local speedChanged: Signal<number> = Signal.new()
local trainingChanged: Signal<Progress.Training?> = Signal.new()
local rebirthsChanged: Signal<number> = Signal.new()
local drinkChanged: Signal<number?> = Signal.new()
local refused: Signal<string> = Signal.new()

local ProgressControls = {}

ProgressControls.name = "ProgressControls"

ProgressControls.SpeedChanged = speedChanged
ProgressControls.TrainingChanged = trainingChanged
ProgressControls.RebirthsChanged = rebirthsChanged
ProgressControls.DrinkChanged = drinkChanged
-- Fires with the code of the server's refusal of a request.
ProgressControls.Refused = refused

-- Stores dependencies and creates state. Must not yield.
function ProgressControls.init(_context: ClientContext) end

-- Connects events and starts loops.
function ProgressControls.start() end

-- The Speed as the server last credited it.
function ProgressControls.speed(): number
	return 0
end

-- The Speed at `now`, server time, as the training in progress makes it grow (decision D71).
function ProgressControls.speedAt(_now: number): number
	return 0
end

-- The training in progress, or nil while the player does not train.
function ProgressControls.training(): Progress.Training?
	return nil
end

-- How many rebirths the player did.
function ProgressControls.rebirths(): number
	return 0
end

-- How many carts the player has.
function ProgressControls.carts(): number
	return 0
end

-- When the Energy Drink ends, in server time, or nil while there is none.
function ProgressControls.drinkUntil(): number?
	return nil
end

-- Asks the server to put the player on their treadmill.
function ProgressControls.mount() end

-- Asks the server to take the player off the treadmill.
function ProgressControls.dismount() end

-- Asks the server for an Energy Drink.
function ProgressControls.buyDrink() end

-- Asks the server for a rebirth.
function ProgressControls.rebirth() end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.ProgressControlsController = ProgressControls

return controller
