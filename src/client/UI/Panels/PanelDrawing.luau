--!strict
-- PanelDrawing: a model drawn on a card of a window, still, in a view of its own whose camera sees all of
-- it and turns a little to each side.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Motion = require(script.Parent.Parent.Motion)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local ThemeWindows = require(script.Parent.Parent.ThemeWindows)

local LOOK = ThemeWindows.Drawing
-- Where the camera looks from before it turns.
local TURN = CFrame.lookAt(Vector3.zero, -LOOK.From)

export type Handle = {
	-- Draws `model`, which it owns from now on, in place of the one it had; nothing for nil.
	read show: (model: Model?) -> (),
	-- Turns the camera, `step` seconds later, while the drawing is on the screen.
	read sway: (step: number) -> (),
}

-- The model drawn, the corners of the box around what shows of it and how long its camera has turned.
type View = {
	port: ViewportFrame,
	camera: Camera,
	model: Model?,
	box: { Vector3 },
	seconds: number,
}

local PanelDrawing = {}

-- The corner of a box of `size` around the origin with that number, from 0 to 7.
local function cornerOf(size: Vector3, index: number): Vector3
	return size * (Vector3.new(index % 2, index // 2 % 2, index // 4) - Vector3.one / 2)
end

-- The corners of the box around the parts of `model` that show. A creature also carries parts nobody
-- sees, larger than it: those of its other poses.
local function boxOf(model: Model): { Vector3 }
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			for index = 0, 7 do
				local corner = part.CFrame * cornerOf(part.Size, index)
				low, high = low:Min(corner), high:Max(corner)
			end
		end
	end
	local box = {}
	if low.X <= high.X then
		for index = 0, 7 do
			table.insert(box, (low + high) / 2 + cornerOf(high - low, index))
		end
	end
	return box
end

-- Puts the camera of `view` where all of its box shows, as near as it can.
local function aim(view: View)
	local room = view.port.AbsoluteSize
	if room.X <= 0 or room.Y <= 0 or #view.box == 0 then
		return
	end
	local angle = LOOK.Sway * math.sin(view.seconds * 2 * math.pi / LOOK.SwaySeconds)
	local turn = CFrame.Angles(0, math.rad(angle), 0) * TURN
	local tall = math.tan(math.rad(LOOK.FieldOfView) / 2) * LOOK.Fill
	local wide = tall * room.X / room.Y
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, corner in view.box do
		local seen = turn:Inverse() * corner
		low, high = low:Min(seen), high:Max(seen)
	end
	local middle, distance = (low + high) / 2, 0
	for _, corner in view.box do
		local from = turn:Inverse() * corner - middle
		local needed = math.max(math.abs(from.X) / wide, math.abs(from.Y) / tall) + from.Z
		distance = math.max(distance, needed)
	end
	view.camera.CFrame = turn * CFrame.new(middle + Vector3.new(0, 0, distance))
end

local function buildPort(parent: Instance): (ViewportFrame, Camera)
	local port = Instance.new("ViewportFrame")
	port.Name = "Drawing"
	port.BackgroundTransparency = 1
	port.Size = UDim2.fromScale(1, 1)
	port.ZIndex = Layers.Z.Line
	port.Ambient, port.LightColor = LOOK.Ambient, LOOK.Light
	port.LightDirection = LOOK.LightDirection
	local camera = Instance.new("Camera")
	camera.FieldOfView = LOOK.FieldOfView
	camera.Parent = port
	port.CurrentCamera = camera
	port.Parent = parent
	return port, camera
end

-- Prepares a drawing that fills `parent`, without a model yet, owned by `trove`.
function PanelDrawing.new(parent: Instance, trove: Packages.Trove): Handle
	local port, camera = buildPort(parent)
	trove:Add(port)
	local view: View = { port = port, camera = camera, model = nil, box = {}, seconds = 0 }
	trove:Connect(port:GetPropertyChangedSignal("AbsoluteSize"), function()
		aim(view)
	end)
	return table.freeze({
		show = function(model: Model?)
			if view.model then
				view.model:Destroy()
			end
			view.model, view.box = model, if model then boxOf(model) else {}
			if model then
				model.Parent = port
				aim(view)
			end
		end,
		sway = function(step: number)
			if view.model and Motion.isShown(port) then
				view.seconds += step
				aim(view)
			end
		end,
	})
end

return PanelDrawing
