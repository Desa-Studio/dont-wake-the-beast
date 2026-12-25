--!strict
-- RunCamera: where the player sees their own training from: behind them and far enough for the runner and
-- the whole beast to fit. How the camera goes there and back is Infra/CameraShot, which it shares with the
-- cart.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.TreadmillEffects)
local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)

export type Zoom = CameraShot.Zoom

local KEY = "training"
-- The camera of the player, and the one that looks at a training. On a phone theirs goes behind the character by
-- itself: it undid the turn as soon as it ended, and the sign of the plot was between it and the runner.
local OWN, STEADY = Enum.CameraType.Custom, Enum.CameraType.Track

local RunCamera = {}

-- The camera that is steady now, or nil.
local steadied: Camera? = nil

-- Starts looking at the training of the player whose limits are `zoom`, through `camera`.
-- While it already does, it goes on: the server starts a training again every tick.
function RunCamera.start(camera: Camera, zoom: Zoom)
	local look = Config.Camera
	if camera.CameraType == OWN then
		camera.CameraType = STEADY
		steadied = camera
	end
	-- Who trains runs to -Z.
	CameraShot.start(KEY, camera, zoom, {
		Studs = look.Studs,
		Pitch = look.Pitch,
		Seconds = look.Seconds,
		Turns = true,
		Yields = false,
	})
end

-- Leaves the camera to the player, as near as it was.
function RunCamera.stop()
	CameraShot.stop(KEY)
	local camera = steadied
	steadied = nil
	if camera and camera.CameraType == STEADY then
		camera.CameraType = OWN
	end
end

-- Moves the camera on by `seconds`, while it turns.
function RunCamera.step(seconds: number)
	CameraShot.step(KEY, seconds)
end

return RunCamera
