--!strict
-- HumanoidEvents: the jumps and deaths of a Humanoid as the engine reports them, and whether it is
-- told to walk, handed to the services as `deps.humanoidEvents`. A jump is the Humanoid entering the
-- Jumping state; a death is its Died event.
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

-- 1 while the player of `humanoid` pushes to walk, and 0 while they do not: the size of its
-- MoveDirection, which was 1 for a push of 0.6 too. Under Server Authority the server moves the
-- character from their input, so it knows.
function HumanoidEvents.pushOf(humanoid: Humanoid): number
	return humanoid.MoveDirection.Magnitude
end

-- Checked here so that a drift from what the services expect fails in this file.
local events: Context.HumanoidEvents = HumanoidEvents

return events
