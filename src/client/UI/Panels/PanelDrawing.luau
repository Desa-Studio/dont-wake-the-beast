--!strict
-- PanelDrawing: a model drawn on a card of a window, still, in a view of its own whose camera sees all of
-- it and turns a little to each side.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Motion = require(script.Parent.Parent.Motion)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local ThemeWindows = require(script.Parent.Parent.ThemeWindows)

local LOOK = ThemeWindows.Drawing
-- How clear a veiled drawing is: at 1 it would not be drawn.
local VEIL = 0.99

export type Handle = {
	-- Draws `model`, which it owns from now on, in place of the one it had; nothing for nil.
	read show: (model: Model?) -> (),
	-- Leaves it too clear to be seen, though drawn, which is what makes the engine bring its meshes.
	read setVeiled: (isVeiled: boolean) -> (),
	-- Turns the camera, `step` seconds later, while the drawing is on the screen.
	read sway: (step: number) -> (),
}

-- The model drawn, the corners of the box around what shows of it and how long its camera has turned.
type View = {
	port: ViewportFrame,
	camera: Camera,
	-- The way the camera looks before it turns.
	look: CFrame,
	model: Model?,
	box: { Vector3 },
	seconds: number,
}

local PanelDrawing = {}

-- The corner of a box of `size` around the origin with that number, from 0 to 7.
local function cornerOf(size: Vector3, index: number): Vector3
	return size * (Vector3.new(index % 2, index // 2 % 2, index // 4) - Vector3.one / 2)
end

-- The two opposite corners of the box around `points`, of which there is at least one.
local function boundsOf(points: { Vector3 }): (Vector3, Vector3)
	local low, high = points[1], points[1]
	for _, point in points do
		low, high = low:Min(point), high:Max(point)
	end
	return low, high
end

-- The corners of the box around the parts of `model` that show. A creature also carries parts nobody
-- sees, larger than it: those of its other poses.
local function boxOf(model: Model): { Vector3 }
	local points = {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			for index = 0, 7 do
				table.insert(points, part.CFrame * cornerOf(part.Size, index))
			end
		end
	end
	local box = {}
	if #points > 0 then
		local low, high = boundsOf(points)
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
	local turn = CFrame.Angles(0, math.rad(angle), 0) * view.look
	local tall = math.tan(math.rad(LOOK.FieldOfView) / 2) * LOOK.Fill
	local wide = tall * room.X / room.Y
	local seen = {}
	for index, corner in view.box do
		seen[index] = turn:Inverse() * corner
	end
	local low, high = boundsOf(seen)
	local middle, distance = (low + high) / 2, 0
	for _, corner in seen do
		local from = corner - middle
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

-- Prepares a drawing that fills `parent`, seen from the side `from`, without a model yet, owned by `trove`.
function PanelDrawing.new(parent: Instance, from: Vector3, trove: Packages.Trove): Handle
	local port, camera = buildPort(parent)
	trove:Add(port)
	local look = CFrame.lookAt(Vector3.zero, -from)
	local view: View =
		{ port = port, camera = camera, look = look, model = nil, box = {}, seconds = 0 }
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
		setVeiled = function(isVeiled: boolean)
			port.ImageTransparency = if isVeiled then VEIL else 0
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
