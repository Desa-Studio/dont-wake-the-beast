--!strict
-- EconomyControls: what the economy HUD and panels read and ask for: the coins, the pen, the
-- coins on it, the upgrades and the beast waiting for room. Until R001-T042 fills it, it is a
-- skeleton: it reads no state, asks for nothing and its signals never fire.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local EconomyConfig = require(ReplicatedStorage.Shared.Config.Economy)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type ClientContext = ClientContext.ClientContext
type Signal<T...> = Packages.Signal<T...>

local coinsChanged: Signal<number> = Signal.new()
local penChanged: Signal<> = Signal.new()
local upgradesChanged: Signal<> = Signal.new()
local fullPenChanged: Signal<Economy.PenEntry?> = Signal.new()
local refused: Signal<string> = Signal.new()

local EconomyControls = {}

EconomyControls.name = "EconomyControls"

-- Each fires when what it names changes; Refused, with the code of a refusal of the server.
EconomyControls.CoinsChanged = coinsChanged
EconomyControls.PenChanged = penChanged
EconomyControls.UpgradesChanged = upgradesChanged
EconomyControls.FullPenChanged = fullPenChanged
EconomyControls.Refused = refused

-- Stores dependencies and creates state. Must not yield.
function EconomyControls.init(_context: ClientContext) end

-- Connects events and starts loops.
function EconomyControls.start() end

-- The player's balance of coins.
function EconomyControls.coins(): number
	return 0
end

-- The beasts in the player's pen.
function EconomyControls.pen(): { Economy.PenEntry }
	return {}
end

-- How many beasts the player's pen holds.
function EconomyControls.penCapacity(): number
	return EconomyConfig.PenStart
end

-- The coins on the player's pen as a function of time, or nil until the server sent them.
function EconomyControls.uncollected(): Economy.Uncollected?
	return nil
end

-- The level of every upgrade of the player.
function EconomyControls.upgrades(): Economy.UpgradeLevels
	return { Pen = 0, Feeder = 0, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 }
end

-- The beast waiting in the player's arms for room in a full pen, or nil when none waits.
function EconomyControls.fullPen(): Economy.PenEntry?
	return nil
end

-- What the pen made while the player was away.
function EconomyControls.offlineEarned(): number
	return 0
end

-- Asks the server to sell the beast `entry` at `index` of the pen.
function EconomyControls.sell(_index: number, _entry: Economy.PenEntry) end

-- Asks the server to make room for the beast that waits: `index` 0 sells it, another index sells
-- that beast of the pen.
function EconomyControls.resolveFullPen(_index: number, _entry: Economy.PenEntry) end

-- Asks the server for the next level of upgrade `name`.
function EconomyControls.buy(_name: Economy.UpgradeName) end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.EconomyControlsController = EconomyControls

return controller
