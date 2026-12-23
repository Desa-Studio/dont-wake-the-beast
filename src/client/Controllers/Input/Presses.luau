--!strict
-- Presses: the part of Input that knows which actions are held down for the game, so that each press
-- begins once and ends once, also when the game lets go of it before the device does.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local InputTypes = require(ReplicatedStorage.Shared.Types.Input)

type GameAction = InputTypes.GameAction

local Presses = {}

local held: { [GameAction]: boolean } = {}

-- The engine says that `action` was pressed. Returns whether it begins: it was not held.
function Presses.begin(action: GameAction): boolean
	if held[action] then
		return false
	end
	held[action] = true
	return true
end

-- The device, or the game, lets go of `action`. Returns whether it ends: it was held. When the game does
-- it first, the release of the device that follows ends nothing.
function Presses.finish(action: GameAction): boolean
	local ends = held[action] == true
	held[action] = nil
	return ends
end

-- The actions held down now.
function Presses.all(): { GameAction }
	local list = {}
	for action in held do
		table.insert(list, action)
	end
	return list
end

return Presses
