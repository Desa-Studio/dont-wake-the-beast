--!strict
-- companions: eight companions at once in the plaza, to see them and to measure what they cost (spec 007,
-- M1-T5; docs/rendimiento.md). It is a script: paste it whole in `execute_luau`, on the Client of a running
-- playtest. In Studio there are not eight players, so it boots a second copy of BeastView and of
-- CompanionView with a clock around each, and eight unseen owners who walk in circles there. It answers a
-- JSON text with the milliseconds per frame of each, moving and standing. Stand near (0, 3, -8) first: farther than
-- 80 studs from the plaza nothing is drawn, and it measures that.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local AssetService = game:GetService("AssetService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Config = require(ReplicatedStorage.Shared.Config.Companions)
local Creatures = require(ReplicatedStorage.Shared.Config.Creatures)

-- What each one is: the creatures there are and the worst mutation, and how long each pass lasts.
local KEYS = {
	"meadow_epic:Shadow",
	"meadow_rare:Crystal",
	"meadow_uncommon:Golden",
	"meadow_common:Shadow",
	"meadow_epic:Golden",
	"meadow_rare:Shadow",
	"meadow_uncommon:Crystal",
	"meadow_epic:Crystal",
}
local SECONDS, SPEED, RADIUS = 10, 16, 6
-- Whether the eight stay there, walking, to look at them: it measures nothing then.
local KEEP = false
local MIDDLE = Vector3.new(0, 3, -30)
local FIRST_USER = 9000000001

-- Reason: LocalScript code, which has no path from ReplicatedStorage to be typed by.
local client = (Players.LocalPlayer :: any).PlayerScripts.Client:Clone() :: any
client.Parent = ReplicatedStorage

local frames = { BeastView = Signal.new() :: any, CompanionView = Signal.new() :: any }
local players: { [number]: Instance }, roots: { [number]: BasePart } = {}, {}
local home = Instance.new("Folder")
home.Name = "CompanionsLab"
home.Parent = Workspace

for index, key in KEYS do
	local player, root = Instance.new("Folder"), Instance.new("Part")
	player:SetAttribute(Config.Attributes.Key, key)
	player:SetAttribute(Config.Attributes.Cheers, 0)
	root.Anchored, root.CanCollide, root.CanQuery, root.Transparency = true, false, false, 1
	root.Parent = home
	players[FIRST_USER + index], roots[FIRST_USER + index] = player, root
end

local function depsWith(frame: any, worldRoot: Instance?): any
	return {
		frame = frame,
		worldRoot = worldRoot,
		clock = os.clock,
		serverTime = os.clock,
		creatures = Creatures,
		cameraPosition = function()
			return (Workspace.CurrentCamera :: Camera).CFrame.Position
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
	}
end

local BeastView, CompanionView =
	require(client.Controllers.BeastView) :: any, require(client.Controllers.CompanionView) :: any
-- Without a world this BeastView draws none of the beasts of the place: only the companions are its own.
local trips = {
	cargo = function()
		return {}
	end,
	sprinting = function()
		return false
	end,
}
BeastView.init({ deps = depsWith(frames.BeastView), BeastView = BeastView, TripControls = trips })
CompanionView.init({ deps = depsWith(frames.CompanionView, home), BeastView = BeastView })
BeastView.start()
CompanionView.start()

local speed, gone = SPEED, 0
local times: { [string]: { number } } = { BeastView = {}, CompanionView = {}, Both = {} }
local connection = RunService.PreRender:Connect(function(seconds: number)
	gone += speed * seconds / RADIUS
	for index in KEYS do
		local angle = gone + index * 2 * math.pi / #KEYS
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local at = MIDDLE + out * RADIUS * (1 + index % 2)
		local ahead = Vector3.new(-out.Z, 0, out.X)
		roots[FIRST_USER + index].CFrame = CFrame.lookAt(at, at + ahead)
	end
	local both = 0
	for _, name in { "CompanionView", "BeastView" } do
		local from = os.clock()
		frames[name]:Fire(seconds)
		local took = (os.clock() - from) * 1000
		both += took
		table.insert(times[name], took)
	end
	table.insert(times.Both, both)
end)

local function digest(values: { number }): { [string]: number }
	table.sort(values)
	local sum = 0
	for _, value in values do
		sum += value
	end
	local function at(share: number): number
		return math.round(values[math.max(1, math.ceil(#values * share))] * 1000) / 1000
	end
	return {
		frames = #values,
		mean = math.round(sum / #values * 1000) / 1000,
		p95 = at(0.95),
		p99 = at(0.99),
		max = at(1),
	}
end

local function pass(): { [string]: { [string]: number } }
	for name in times do
		times[name] = {}
	end
	task.wait(SECONDS)
	local found = {}
	for name, values in times do
		found[name] = digest(values)
	end
	return found
end

-- The meshes arrive meanwhile.
task.wait(6)
if KEEP then
	return "kept"
end
local moving = pass()
speed = 0
task.wait(3)
local standing = pass()
connection:Disconnect()
local shown = #home:GetDescendants()
home:Destroy()
client:Destroy()
return HttpService:JSONEncode({ moving = moving, standing = standing, instances = shown })
