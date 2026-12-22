--!strict
-- Settings: owns `profile.settings`: whether the sound and the music play and how many effects show
-- (decision D98). A skeleton until R001-T110: it publishes nothing and does not answer SetSettings
-- yet.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Context = require(ReplicatedStorage.Shared.Types.Context)

local Settings = {}

Settings.name = "Settings"

-- Stores dependencies. Must not yield.
function Settings.init(_context: Context.ServerContext) end

function Settings.start() end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.SettingsService = Settings

return service
