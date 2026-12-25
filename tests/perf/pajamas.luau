--!strict
-- pajamas: eight players in the pajamas of the first rebirth, to see them and to measure what they cost (spec 012,
-- AL). It is a script: paste it whole in `execute_luau`, on the Client of a running playtest, with the window of
-- Studio in sight. In Studio there are not eight players, so it boots a second copy of PajamasView with a clock
-- around it, and eight copies of the own body that go to and fro. It answers a JSON text: the milliseconds per
-- frame of the view, what the longest dressing of a body took, and the draw calls and triangles without the
-- pajamas and with them.
local AssetService = game:GetService("AssetService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local Workspace = game:GetService("Workspace")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Config = require(ReplicatedStorage.Shared.Config.Pajamas)

local COUNT, SECONDS, FIRST_USER = 8, 8, 9000000001
-- Whether they stay there, dressed, to look at them.
local KEEP = false

local own = assert(Players.LocalPlayer.Character, "expected the own body")
-- Reason: LocalScript code, which has no path from ReplicatedStorage to be typed by.
local client = (Players.LocalPlayer :: any).PlayerScripts.Client:Clone() :: any
client.Parent = ReplicatedStorage
local PajamasView = require(client.Controllers.PajamasView) :: any

local frame = Signal.new() :: any
local players: { [number]: Instance }, roots: { [number]: BasePart } = {}, {}
local home = Instance.new("Folder")
home.Name = "PajamasLab"
home.Parent = Workspace
local camera = Workspace.CurrentCamera :: Camera
local ahead = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
local middle = camera.CFrame.Position + ahead.Unit * 18

own.Archivable = true
for index = 1, COUNT do
	local body = own:Clone()
	for _, item in body:GetChildren() do
		if string.sub(item.Name, 1, 6) == "Pajama" or item:IsA("LuaSourceContainer") then
			item:Destroy()
		end
	end
	local root = body:FindFirstChild("HumanoidRootPart") :: BasePart
	root.Anchored = true
	local across = (index - (COUNT + 1) / 2) * 3.4
	local at = Vector3.new(middle.X, own:GetPivot().Y, middle.Z)
	body:PivotTo(CFrame.lookAt(at, at - ahead) * CFrame.new(across, 0, 0))
	body.Parent = home
	local player = Instance.new("Folder")
	players[FIRST_USER + index], roots[FIRST_USER + index] = player, root
end

PajamasView.init({
	deps = {
		frame = frame,
		cameraPosition = function()
			return camera.CFrame.Position
		end,
		players = function()
			return players
		end,
		rootOf = function(userId: number)
			return roots[userId]
		end,
		createMeshPart = function(meshId: string)
			return AssetService:CreateMeshPartAsync(
				Content.fromUri(meshId),
				{ CollisionFidelity = Enum.CollisionFidelity.Box }
			)
		end,
	},
	Effects = { cheer = function() end },
})
PajamasView.start()

local times: { number } = {}
local rests, gone = {} :: { [number]: CFrame }, 0
for userId, root in roots do
	rests[userId] = root.CFrame
end
local connection = RunService.PreRender:Connect(function(seconds: number)
	gone += seconds
	for userId, root in roots do
		root.CFrame = rests[userId] * CFrame.new(0, 0, math.sin(gone * 3 + userId) * 2)
	end
	local from = os.clock()
	frame:Fire(seconds)
	table.insert(times, (os.clock() - from) * 1000)
end)

local function digest(): { [string]: number }
	times = {}
	task.wait(SECONDS)
	table.sort(times)
	local sum = 0
	for _, value in times do
		sum += value
	end
	local function round(value: number): number
		return math.round(value * 1000) / 1000
	end
	return {
		frames = #times,
		mean = round(sum / #times),
		p95 = round(times[math.ceil(#times * 0.95)]),
		max = round(times[#times]),
		drawCalls = Stats.SceneDrawcallCount,
		triangles = Stats.SceneTriangleCount,
	}
end

task.wait(3)
local bare = digest()
times = {}
for _, player in players do
	player:SetAttribute(Config.Attribute, true)
end
task.wait(1)
local dressing = 0
for _, value in times do
	dressing = math.max(dressing, value)
end
task.wait(3)
local worn = digest()
if not KEEP then
	connection:Disconnect()
	home:Destroy()
	client:Destroy()
end
return HttpService:JSONEncode({ bare = bare, worn = worn, dressing = dressing })
