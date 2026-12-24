--!strict
-- LiveConfig: one key of Roblox's live config, which the team changes without publishing the game. Only
-- the server reads it: nothing of it reaches a client.
local ConfigService = game:GetService("ConfigService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Gift = require(ReplicatedStorage.Shared.Types.Gift)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

-- Reason: ConfigService is newer than the types of the analyzer.
type Snapshot = any

local LiveConfig = {}

-- Returns the source of what `key` holds. The snapshot of Roblox does not change by itself: each read
-- brings what is published, and `Changed` says that there is something new to read.
function LiveConfig.source(key: string): Gift.CodeSource
	local changed: Packages.Signal<> = Signal.new()
	local snapshot: Snapshot = nil
	return table.freeze({
		read = function(): unknown
			if snapshot == nil then
				local opened: Snapshot = (ConfigService :: any):GetConfigAsync()
				snapshot = opened
				opened.UpdateAvailable:Connect(function()
					changed:Fire()
				end)
			else
				snapshot:Refresh()
			end
			return snapshot:GetValue(key)
		end,
		Changed = changed,
	})
end

return LiveConfig
