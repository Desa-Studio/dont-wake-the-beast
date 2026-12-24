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

-- What stands for the number of a cart when the player left theirs parked.
PullCamera.LEFT = 0

-- The cart the camera is drawn back for, by its number, or nil, and for how long it has not been here.
local seen: number? = nil
local gone = 0

-- The number of the cart of `carts` that the player `userId` pulls now, LEFT if it is parked, or nil if
-- it is not here: it broke, or it gives way to a better one.
function PullCamera.pulledBy(userId: number, carts: { [unknown]: Seen }): number?
	for _, cart in carts do
		local model = cart.model
		if model:GetAttribute("OwnerUserId") == userId and cart.body then
			return if model:GetAttribute("Mode") == "out" then cart.index else PullCamera.LEFT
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
-- `index`, LEFT or nil, as pulledBy says. One that is not here is waited for a moment: a rebirth takes a
-- cart away and brings a better one, whose body is looked for a few times per second.
function PullCamera.step(zoom: CameraShot.Zoom, index: number?, seconds: number)
	local camera = Workspace.CurrentCamera
	if camera and camera.CameraType == Enum.CameraType.Scriptable then
		-- A film has it, such as that of a Legendary: where it is now is not where the player had it.
		return
	end
	-- First: a camera that is let go in this frame comes back before the next one moves it.
	CameraShot.step(KEY, seconds)
	gone = if index then 0 else gone + seconds
	if index or gone > CartLooks.Camera.Hold then
		follow(zoom, index)
	end
end

return PullCamera
