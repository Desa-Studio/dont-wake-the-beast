--!strict
-- Poses: what the controller of the bodies offers its peers; ClientContext wraps it.
local Pose = require(script.Parent.Pose)

export type PosesApi = {
	-- Has the player `userId` hold the beast of `model` with their hands there, from now on. Said again
	-- while they do, it only moves the hands.
	read hold: (userId: number, hands: Pose.Hands, model: Instance) -> (),
	-- They do not hold the beast of `model` any more. With `down` they have just put it on the ground.
	read letGo: (userId: number, model: Instance, down: boolean) -> (),
	-- Where the beast they hold is now, from where they were told to hold it: it goes with the body.
	read swayOf: (userId: number) -> CFrame,
}

return {}
