--!strict
-- Main: the only LocalScript of the client. Lists every module in boot order and runs the lifecycle.
local AssetService = game:GetService("AssetService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Creatures = require(ReplicatedStorage.Shared.Config.Creatures)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Net = require(ReplicatedStorage.Shared.Infra.Net)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

local Controllers = script.Parent.Controllers
local BeastView = require(Controllers.BeastView)
local BiomeControls = require(Controllers.BiomeControls)
local CartControls = require(Controllers.CartControls)
local CartView = require(Controllers.CartView)
local Carry = require(Controllers.Carry)
local Audio = require(Controllers.Audio)
local EconomyControls = require(Controllers.EconomyControls)
local Effects = require(Controllers.Effects)
local Input = require(Controllers.Input)
local NetClient = require(Controllers.NetClient)
local PanelControls = require(Controllers.PanelControls)
local PenView = require(Controllers.PenView)
local ProgressControls = require(Controllers.ProgressControls)
local TreadmillView = require(Controllers.TreadmillView)
local TripControls = require(Controllers.TripControls)
local WildBeastView = require(Controllers.WildBeastView)
local ClientState = require(script.Parent.State.ClientState)
local App = require(script.Parent.UI.App)
local Assets = require(script.Parent.UI.Assets)

-- Boot order. Every `init` runs before any `start`, each phase in this order: the interface goes
-- last because it reads what the controllers and ClientState set up.
local MODULES: { Lifecycle.Module } = {
	NetClient,
	ClientState,
	Input,
	BeastView,
	Carry,
	TripControls,
	EconomyControls,
	ProgressControls,
	CartControls,
	BiomeControls,
	PanelControls,
	PenView,
	TreadmillView,
	CartView,
	WildBeastView,
	Effects,
	Audio,
	App,
}

local localPlayer = Players.LocalPlayer

-- The root part of the character of the player with that UserId, while it is in the world.
local function rootOf(userId: number): BasePart?
	local player = Players:GetPlayerByUserId(userId)
	local character = player and player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- What the controllers receive from outside; tests replace these with doubles. `Net.client`
-- waits here, before the lifecycle, for the remotes the server created.
local deps: ClientContext.ClientDeps = {
	net = Net.client(),
	-- The engine reads a player's input from the actions that hang from that Player.
	inputOwner = localPlayer,
	-- The interface lives in the PlayerGui, which the engine creates with the player.
	guiRoot = localPlayer:WaitForChild("PlayerGui"),
	frame = RunService.PreRender,
	-- The blocks of the beasts are local parts in the world.
	worldRoot = Workspace,
	-- A dead character stands nowhere, though its root lies in the world until the next one comes.
	ownPosition = function()
		local root = rootOf(localPlayer.UserId)
		local humanoid = root and root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
		return if root and humanoid and humanoid.Health > 0 then root.Position else nil
	end,
	cameraPosition = function()
		local camera = Workspace.CurrentCamera
		return if camera then camera.CFrame.Position else nil
	end,
	rootOf = rootOf,
	clock = os.clock,
	-- The clock the client shares with the server (decision D53).
	serverTime = function()
		return Workspace:GetServerTimeNow()
	end,
	userId = localPlayer.UserId,
	sounds = Assets.Sounds,
	-- Shows or hides the engine's touch controls and their UI (GuiService.TouchControlsEnabled).
	setTouchControls = function(on: boolean)
		GuiService.TouchControlsEnabled = on
	end,
	creatures = Creatures,
	-- The pieces of a creature are only seen: a box is all their collision needs.
	createMeshPart = function(meshId: string): BasePart
		return AssetService:CreateMeshPartAsync(
			Content.fromUri(meshId),
			{ CollisionFidelity = Enum.CollisionFidelity.Box }
		)
	end,
}

-- The context the modules are typed against, spelled out. The analyzer fails here when a field of
-- ClientContext has no module; Lifecycle fails at boot when MODULES does not build exactly this.
local expected: ClientContext.ClientContext = {
	deps = deps,
	NetClient = NetClient,
	ClientState = ClientState,
	Input = Input,
	BeastView = BeastView,
	Carry = Carry,
	TripControls = TripControls,
	EconomyControls = EconomyControls,
	ProgressControls = ProgressControls,
	CartControls = CartControls,
	BiomeControls = BiomeControls,
	PanelControls = PanelControls,
	PenView = PenView,
	TreadmillView = TreadmillView,
	CartView = CartView,
	WildBeastView = WildBeastView,
	Effects = Effects,
	Audio = Audio,
	App = App,
}

Lifecycle.run(MODULES, deps, expected)
Log.info("Main", `client started with {#MODULES} modules`)
