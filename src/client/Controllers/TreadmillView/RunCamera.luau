--!strict
-- RunCamera: where the player sees their own training from: behind them and far enough for the runner and
-- the whole beast to fit. It turns there once, when they get on; from then on they look where they like.
-- When they get off, the camera comes as near as it was. The distance goes through the limits of the zoom,
-- which are the player's again once the camera got there.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.TreadmillEffects)

-- The two limits of the zoom of a player.
export type Zoom = { CameraMinZoomDistance: number, CameraMaxZoomDistance: number }

type Shot = {
	read camera: Camera,
	read zoom: Zoom,
	-- The limits the player had, and how far the camera was.
	read least: number,
	read most: number,
	read studs: number,
	-- Where the camera looked when they got on.
	read from: Vector3,
	elapsed: number,
}

-- As near as this the player looks through their own eyes, and no nearer than that they get back, in studs.
local FIRST_PERSON, NEAREST = 1.5, 10

local RunCamera = {}

local shot: Shot? = nil
-- The zoom to give its limits back to, a frame after the camera came near again.
local giveBack: Shot? = nil

-- Starts looking at the training of the player whose limits are `zoom`, through `camera`.
-- While it already does, it goes on: the server starts a training again every tick.
function RunCamera.start(camera: Camera, zoom: Zoom)
	if shot then
		return
	end
	-- Who got off in this very frame is still as far as the last training had them.
	local before = giveBack
	RunCamera.step(0)
	local studs = (camera.CFrame.Position - camera.Focus.Position).Magnitude
	shot = {
		camera = camera,
		zoom = zoom,
		least = zoom.CameraMinZoomDistance,
		most = zoom.CameraMaxZoomDistance,
		studs = if before then before.studs else studs,
		from = camera.CFrame.LookVector,
		elapsed = 0,
	}
end

-- Leaves the camera to the player, as near as it was.
function RunCamera.stop()
	local current = shot
	if current then
		shot = nil
		-- A wall behind the player had the camera nearer than they want it; in first person, they do.
		local wanted = if current.studs > FIRST_PERSON
			then math.max(current.studs, NEAREST)
			else current.studs
		local studs = math.clamp(wanted, current.least, current.most)
		current.zoom.CameraMinZoomDistance = current.least
		-- The camera script comes this near; the limit goes back in the next frame.
		current.zoom.CameraMaxZoomDistance = math.max(studs, current.least)
		giveBack = current
	end
end

-- Moves the camera on by `seconds`, while it turns.
function RunCamera.step(seconds: number)
	local before = giveBack
	if before then
		giveBack = nil
		before.zoom.CameraMaxZoomDistance = before.most
	end
	local current = shot
	local look = Config.Camera
	if current == nil then
		return
	elseif current.elapsed >= look.Seconds then
		-- It got there: from now on they come nearer if they like.
		current.zoom.CameraMinZoomDistance = current.least
		return
	end
	current.elapsed = math.min(current.elapsed + seconds, look.Seconds)
	local share = current.elapsed / look.Seconds
	local eased = share * share * (3 - 2 * share)
	local near = math.min(look.Studs, current.most)
	if current.studs < near then
		current.zoom.CameraMinZoomDistance =
			math.max(current.studs + (near - current.studs) * eased, current.least)
	end
	local camera = current.camera
	local yaw = math.atan2(-current.from.X, -current.from.Z)
	local pitch = math.asin(math.clamp(current.from.Y, -1, 1))
	local turn =
		CFrame.fromOrientation(pitch + (math.rad(look.Pitch) - pitch) * eased, yaw * (1 - eased), 0)
	camera.CFrame = CFrame.new(camera.CFrame.Position) * turn
end

return RunCamera
