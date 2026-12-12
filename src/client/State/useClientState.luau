--!strict
-- useClientState: how a screen follows one key of the client state. The interface has no
-- component library (D44), so this is a subscription and not a hook: the screen passes the
-- function that updates its pieces.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local ClientState = require(script.Parent.ClientState)

-- Calls `onChange` with the value `key` has now and again every time the server changes it.
-- Returns the connection, which the screen adds to its trove. Throws on a key outside StateKeys.
local function useClientState(key: string, onChange: (value: unknown) -> ()): Packages.Connection
	local changed = ClientState.changed(key)
	onChange(ClientState.get(key))
	return changed:Connect(onChange)
end

return useClientState
