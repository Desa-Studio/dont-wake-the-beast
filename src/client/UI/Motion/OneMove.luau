--!strict
-- OneMove: what moves one piece to one place or another, one move at a time. Each move has a tween of its
-- own: of two that are kept, both played in one frame while either still moves, the wrong one wins, and the
-- piece stays where the player did not leave it (as Windows).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Packages = require(ReplicatedStorage.Shared.Types.Packages)

local OneMove = {}

-- Returns what takes `instance` from where it is to `goal`, and leaves whatever move it was in. `trove` owns
-- the move in course.
function OneMove.new(
	instance: Instance,
	trove: Packages.Trove
): (info: TweenInfo, goal: { [string]: unknown }) -> ()
	local moves = trove:Extend()
	return function(info: TweenInfo, goal: { [string]: unknown })
		moves:Clean()
		local tween: Tween = moves:Add(TweenService:Create(instance, info, goal))
		tween:Play()
	end
end

return OneMove
