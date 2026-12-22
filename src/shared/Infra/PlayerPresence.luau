--!strict
-- PlayerPresence: tells when a player sees the game. A player exists from the moment they start
-- to join, which can be long before: the game is still loading, or an ad is in front of it.

local PlayerPresence = {}

-- Player.Presence and its enum are newer than the types of the analyzer: a plain string keeps it
-- from looking the property up.
local PROPERTY: string = "Presence"
-- Reason: see PROPERTY.
local CONNECTED = (Enum :: any).PlayerPresence.Connected

-- Calls `fn` once `player` sees the game: at once if they already do. Returns what stops waiting.
function PlayerPresence.whenConnected(player: Player, fn: () -> ()): () -> ()
	local function isConnected(): boolean
		-- Reason: see PROPERTY.
		return (player :: any).Presence == CONNECTED
	end
	if isConnected() then
		fn()
		return function() end
	end
	local connection: RBXScriptConnection? = nil
	local function stop()
		if connection then
			connection:Disconnect()
			connection = nil
		end
	end
	connection = player:GetPropertyChangedSignal(PROPERTY):Connect(function()
		-- With deferred signals a change already queued still arrives after `stop`.
		if connection and isConnected() then
			stop()
			fn()
		end
	end)
	return stop
end

return PlayerPresence
