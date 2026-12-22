--!strict
-- SettingsControls: the sound, the music and the effects the player chose (decision D98). Nobody
-- asks it for the detail or the volume: it hands them to whoever draws and plays. A skeleton until
-- R001-T110: everything stays as the game starts, and a change changes nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local ProfileChecks = require(ReplicatedStorage.Shared.Rules.ProfileChecks)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Settings = require(ReplicatedStorage.Shared.Types.Settings)

-- What the player has until the server says otherwise.
local DEFAULTS: Settings.Settings = table.freeze(ProfileChecks.defaultSettings())

local changed: Packages.Signal<> = Signal.new()

local SettingsControls = {}

SettingsControls.name = "SettingsControls"

-- Fires when a setting, or what Auto means now, changed.
SettingsControls.Changed = changed

-- Stores dependencies. Must not yield.
function SettingsControls.init(_context: ClientContext.ClientContext) end

function SettingsControls.start() end

-- Whether the server already sent the settings.
function SettingsControls.isLoaded(): boolean
	return false
end

-- The three settings as they are now.
function SettingsControls.get(): Settings.Settings
	return DEFAULTS
end

-- Turns the sound effects on or off.
function SettingsControls.setSound(_on: boolean) end

-- Turns the music on or off.
function SettingsControls.setMusic(_on: boolean) end

-- Chooses how many effects show.
function SettingsControls.setEffects(_choice: Settings.EffectsChoice) end

-- How much of the drawings and effects shows now: the choice, or what Auto means at the moment.
function SettingsControls.detail(): Creature.Detail
	return "High"
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.SettingsControlsController = SettingsControls

return controller
