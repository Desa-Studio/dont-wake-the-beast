--!strict
-- LiveConfig: the live config of Roblox, which the team changes without publishing the game. Only the server
-- reads it: nothing of it reaches a client by itself.
local ConfigService = game:GetService("ConfigService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Live = require(ReplicatedStorage.Shared.Types.Live)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

-- Reason: ConfigService is newer than the types of the analyzer.
type Snapshot = any

local LiveConfig = {}

-- The source of what `valueOf` takes from the snapshot. The snapshot of Roblox does not change by itself: each read
-- brings what is published, and `Changed` says that there is something new to read.
local function sourceOf(valueOf: (snapshot: Snapshot) -> unknown): Live.Source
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
			return valueOf(snapshot)
		end,
		Changed = changed,
	})
end

-- Returns the source of what `key` holds.
function LiveConfig.source(key: string): Live.Source
	return sourceOf(function(snapshot: Snapshot): unknown
		return snapshot:GetValue(key)
	end)
end

-- Returns the source of what all of `keys` hold, by key, without those that are not there.
function LiveConfig.sourceOfAll(keys: { string }): Live.Source
	return sourceOf(function(snapshot: Snapshot): unknown
		local values: { [string]: unknown } = {}
		for _, key in keys do
			values[key] = snapshot:GetValue(key)
		end
		return values
	end)
end

return LiveConfig
