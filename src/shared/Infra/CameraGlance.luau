--!strict
-- CameraGlance: shows some frames from elsewhere without taking the camera from the player (spec 009, L). The
-- scripts of Roblox read where the camera looks to turn it and, once the frame is drawn, the engine does to
-- walk the way the player presses: it is moved after the first and put back before the second (seen in play: at
-- the start of the next frame it is late, and the player ran backwards). A film, which has the camera itself,
-- goes first.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local SHOW = "CameraGlance"
local TURN = 2 * math.pi

local CameraGlance = {}

-- Where the next frames are seen from, and how much of the way there, from 0 to 1.
local target: CFrame? = nil
local share = 0
-- Where the player looked from in the frame that is shown now, and how far round the last one went: it keeps
-- going the same way when it is half a turn.
local own: CFrame? = nil
local turned: number? = nil

-- `angle` as near as it gets to `near`, a whole number of turns away.
local function towards(angle: number, near: number): number
	return angle - TURN * math.round((angle - near) / TURN)
end

-- Has the frames from now on be seen `part` of the way from the camera of the player to `at`; nil for theirs.
function CameraGlance.look(at: CFrame?, part: number)
	target, share = at, part
	if at == nil then
		turned = nil
	end
end

-- Gives `camera` back as the player had it.
function CameraGlance.giveBack(camera: Camera)
	local mine = own
	own = nil
	if mine and camera.CameraType ~= Enum.CameraType.Scriptable then
		camera.CFrame = mine
	end
end

-- Where the player has `camera`, whatever the frame is seen from.
function CameraGlance.ownOf(camera: Camera): CFrame
	return own or camera.CFrame
end

-- Moves `camera` for this frame. It goes round level, not over the top.
function CameraGlance.show(camera: Camera)
	local at = target
	if at == nil or share <= 0 or camera.CameraType == Enum.CameraType.Scriptable then
		return
	end
	local from = camera.CFrame
	own = from
	local pitch, yaw = from:ToOrientation()
	local toPitch, toYaw = at:ToOrientation()
	local turn = towards(toYaw - yaw, turned or 0)
	turned = turn
	camera.CFrame = CFrame.new(from.Position:Lerp(at.Position, share))
		* CFrame.fromOrientation(pitch + (toPitch - pitch) * share, yaw + turn * share, 0)
end

-- Starts moving the camera of the game around its own scripts.
function CameraGlance.start()
	local function with(act: (camera: Camera) -> ()): (number) -> ()
		return function(_seconds: number)
			local camera = Workspace.CurrentCamera
			if camera then
				act(camera)
			end
		end
	end
	RunService:BindToRenderStep(SHOW, Enum.RenderPriority.Last.Value, with(CameraGlance.show))
	RunService.PreAnimation:Connect(with(CameraGlance.giveBack))
end

return CameraGlance
