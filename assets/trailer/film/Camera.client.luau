--!strict
-- Camera: shoots what Director sets up. The screen goes green in the slate, just before each shot, and red just after it, so that
-- assets/trailer/film/takes.py finds every shot in a recording to the frame.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local Workspace = game:GetService("Workspace")

local Shots = require(ReplicatedStorage:WaitForChild("FilmShots")) :: any

-- How long the slate lasts, before the first frame and after the last one.
local SLATE = 0.3
-- How much bigger the pieces of the HUD are in a shot.
local HUD_SCALE = 1.9
-- After the camera of Roblox.
local PRIORITY = Enum.RenderPriority.Camera.Value + 1

local player = Players.LocalPlayer
local screen = player:WaitForChild("PlayerGui")

local slate = Instance.new("ScreenGui")
slate.Name = "FilmSlate"
slate.IgnoreGuiInset = true
slate.DisplayOrder = 1000
slate.ScreenInsets = Enum.ScreenInsets.None
local colour = Instance.new("Frame")
colour.Size = UDim2.fromScale(1, 1)
colour.BorderSizePixel = 0
colour.Visible = false
colour.Parent = slate
slate.Parent = screen

-- Where the pieces of the HUD that a shot does not want wait for it to end.
local drawer = Instance.new("ScreenGui")
drawer.Name = "FilmDrawer"
drawer.Enabled = false
drawer.Parent = screen

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
end)

-- The root of the HUD: the one frame App hangs its pieces from.
local function hudRoot(): Instance?
	local hud = screen:FindFirstChild("Hud")
	return if hud then hud:FindFirstChildWhichIsA("Frame") else nil
end

-- Leaves on the screen only the pieces of the HUD called `kept`, and no label in the world: they carry the name of the account.
local function dressScreen(kept: { string })
	for _, gui in screen:GetChildren() do
		if gui:IsA("ScreenGui") and gui ~= slate and gui ~= drawer then
			gui.Enabled = gui.Name == "Hud" and #kept > 0
		end
	end
	local root = hudRoot()
	if root then
		for _, piece in root:GetChildren() do
			if piece:IsA("GuiObject") and not table.find(kept, piece.Name) then
				piece.Parent = drawer
			end
		end
		for _, piece in drawer:GetChildren() do
			if table.find(kept, piece.Name) then
				piece.Parent = root
				-- The bar is made to be read by who plays: in a video seen on a phone it has to be bigger.
				if piece:IsA("GuiObject") and not piece:FindFirstChild("FilmScale") then
					local scale = Instance.new("UIScale")
					scale.Name = "FilmScale"
					scale.Scale = HUD_SCALE
					scale.Parent = piece
				end
			end
		end
	end
end

-- What never is in a shot: the marks and labels over things, which say the name of the account, and the butterflies, which fly
-- into a camera that is near the player. Taken out of the game for good: each keeps drawing where nobody sees.
local LABELS = { "WeightMarks", "PlotLabels", "DeliveryTag" }
local function strip()
	for _, name in LABELS do
		local holder = screen:FindFirstChild(name)
		if holder then
			holder.Parent = nil
		end
	end
	local scenery = Workspace:FindFirstChild("SceneryViews")
	for _, item in if scenery then scenery:GetChildren() else {} do
		if item.Name == "Wing" then
			item.Parent = nil
		end
	end
end

-- The companion of the player, out of the shots that are of one beast.
local pets: Instance? = nil
local function showPet(on: boolean)
	pets = pets or Workspace:FindFirstChild("CompanionViews")
	if pets then
		pets.Parent = if on then Workspace else nil
	end
end

local function press(name: string, on: boolean)
	local action = player:FindFirstChild(name, true)
	if action and action:IsA("InputAction") then
		action:Fire(on)
	end
end

-- Pushes the stick of the player so that they go towards `way`, on the ground, as fast as it is long: with Server Authority nothing
-- else moves them. The stick is read from where the camera looks.
local function walk(way: Vector3, camera: Camera)
	local stick = player:FindFirstChild("MoveAction", true)
	if stick and stick:IsA("InputAction") then
		local ahead = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
		ahead = if ahead.Magnitude > 0.01 then ahead.Unit else -Vector3.zAxis
		local right = ahead:Cross(Vector3.yAxis)
		stick:Fire(Vector2.new(way:Dot(right), way:Dot(ahead)))
	end
end

local held: { [string]: boolean } = {}
local function hold(name: string, span: { number }?, t: number)
	local on = span ~= nil and t >= span[1] and t < span[2]
	if held[name] ~= on then
		held[name] = on
		press(name, on)
	end
end

-- Where the camera is in this frame of a shot, or nil between shots.
local aim: { at: CFrame, view: number }? = nil
local function point()
	local camera = Workspace.CurrentCamera
	if aim and camera then
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame, camera.FieldOfView = aim.at, aim.view
	end
end
-- The short films of the game take the camera in this event: here they do not.
RunService.PreRender:Connect(point)

local shown: unknown = nil
local isWalking = false
RunService:BindToRenderStep("FilmCamera", PRIORITY, function()
	local name = Workspace:GetAttribute("Film")
	local shot = if type(name) == "string" then Shots[name] else nil
	local camera = Workspace.CurrentCamera
	if name ~= shown then
		shown = name
		if shot then
			dressScreen(shot.hud or {})
			showPet(shot.pet == true)
			strip()
		end
	end
	aim = nil
	if shot == nil or camera == nil then
		if camera and isWalking then
			isWalking = false
			walk(Vector3.zero, camera)
		end
		colour.Visible = false
		return
	end
	local startsAt = Workspace:GetAttribute("FilmAt")
	local t = Workspace:GetServerTimeNow() - (if type(startsAt) == "number" then startsAt else 0)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local place = if root and root:IsA("BasePart") then root.Position else shot.from
	-- Walks: the last order whose second has come.
	local home = Workspace:GetAttribute("FilmHome") or Vector3.zero
	isWalking = true
	local target: Vector3? = nil
	for _, order in shot.walk or {} do
		if t >= order.at then
			target = if order.home then home + order.to else order.to
		end
	end
	local way = if target then (target - place) * Vector3.new(1, 0, 1) else Vector3.zero
	local humanoid = character and character:FindFirstChildWhichIsA("Humanoid")
	local fastest = if humanoid then math.max(humanoid.WalkSpeed, 1) else 16
	local push = math.min((shot.pace or fastest) / fastest, 1)
	walk(if way.Magnitude > 1 then way.Unit * push else Vector3.zero, camera)
	hold("Capture", shot.capture, t)
	hold("Sprint", shot.sprint, t)

	local at, view = shot.camera(
		math.clamp(t, 0, shot.seconds),
		{ root = place, beast = Workspace:GetAttribute("FilmBeast") or place, home = home }
	)
	-- The game shakes the camera of the player through this; here nobody else would read it.
	if humanoid then
		at *= CFrame.new(humanoid.CameraOffset)
	end
	aim = { at = at, view = view }
	point()
	colour.Visible = (t < 0 and t > -SLATE) or t > shot.seconds
	colour.BackgroundColor3 = if t < 0 then Color3.new(0, 1, 0) else Color3.new(1, 0, 0)
end)
