--!strict
-- HumanoidEvents: the jumps and deaths of a Humanoid as the engine reports them, handed to the
-- services as `deps.humanoidEvents`. A jump is the Humanoid entering the Jumping state; a death is
-- its Died event.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Context = require(ReplicatedStorage.Shared.Types.Context)

local HumanoidEvents = {}

-- Calls `fn` each time `humanoid` enters the Jumping state; returns what stops the calls.
function HumanoidEvents.onJumped(humanoid: Humanoid, fn: () -> ()): () -> ()
	local connection = humanoid.StateChanged:Connect(
		function(_old: Enum.HumanoidStateType, new: Enum.HumanoidStateType)
			if new == Enum.HumanoidStateType.Jumping then
				fn()
			end
		end
	)
	return function()
		connection:Disconnect()
	end
end

-- Calls `fn` when `humanoid` dies; returns what stops the call.
function HumanoidEvents.onDied(humanoid: Humanoid, fn: () -> ()): () -> ()
	local connection = humanoid.Died:Connect(fn)
	return function()
		connection:Disconnect()
	end
end

-- Checked here so that a drift from what the services expect fails in this file.
local events: Context.HumanoidEvents = HumanoidEvents

return events
