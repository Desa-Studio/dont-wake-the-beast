--!strict
-- PullCamera: has the player see themselves and the whole cart while they pull it. The longer the cart, the
-- farther and higher the camera goes, once, when it is hitched; it comes back when they leave it. Who looks
-- through their own eyes is left alone.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CartLooks = require(ReplicatedStorage.Shared.Config.CartLooks)
local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)

-- What it needs of a cart: its model, its number and its body, which comes and goes with streaming.
export type Seen = { read model: Model, read index: number, read body: BasePart? }

local KEY = "cart"

local PullCamera = {}

-- The cart the camera is drawn back for, by its number, or nil.
local seen: number? = nil

-- The number of the cart of `carts` that the player `userId` pulls now, or nil.
function PullCamera.pulledBy(userId: number, carts: { [unknown]: Seen }): number?
	for _, cart in carts do
		local model = cart.model
		local isOut = model:GetAttribute("Mode") == "out" and cart.body ~= nil
		if isOut and model:GetAttribute("OwnerUserId") == userId then
			return cart.index
		end
	end
	return nil
end

-- Shows cart `index` to the player whose limits are `zoom`, or nothing with nil.
local function follow(zoom: CameraShot.Zoom, index: number?)
	if index == seen then
		return
	end
	seen = index
	CameraShot.stop(KEY)
	local look, camera = if index then CartLooks.Looks[index] else nil, Workspace.CurrentCamera
	if look and camera and not CameraShot.isFirstPerson(camera) then
		local shot = CartLooks.Camera
		CameraShot.start(KEY, camera, zoom, {
			Studs = shot.Behind + look.Size.Z,
			Pitch = shot.Pitch,
			Seconds = shot.Seconds,
			Turns = false,
			Yields = true,
		})
	end
end

-- Moves the camera of the player whose limits are `zoom` on by `seconds`, once a frame, while they pull cart
-- `index`, or none with nil.
function PullCamera.step(zoom: CameraShot.Zoom, index: number?, seconds: number)
	-- First: a camera that is let go in this frame comes back before the next one moves it.
	CameraShot.step(KEY, seconds)
	follow(zoom, index)
end

return PullCamera
