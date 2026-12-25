--!strict
-- Main: the only LocalScript of the client. Lists every module in boot order and runs the lifecycle.
local AssetService = game:GetService("AssetService")
local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Creatures = require(ReplicatedStorage.Shared.Config.Creatures)
local CreatureFaces = require(ReplicatedStorage.Shared.Config.Faces)
local GuardsConfig = require(ReplicatedStorage.Shared.Config.Guards)
local MapPieces = require(ReplicatedStorage.Shared.Config.MapPieces)
local TreadmillModels = require(ReplicatedStorage.Shared.Config.TreadmillModels)
local CameraGlance = require(ReplicatedStorage.Shared.Infra.CameraGlance)
local Character = require(ReplicatedStorage.Shared.Infra.Character)
local ChatPrefix = require(ReplicatedStorage.Shared.Infra.ChatPrefix)
local ChatWindow = require(ReplicatedStorage.Shared.Infra.ChatWindow)
local InvitePrompt = require(ReplicatedStorage.Shared.Infra.InvitePrompt)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Net = require(ReplicatedStorage.Shared.Infra.Net)
local InputUse = require(ReplicatedStorage.Shared.Infra.InputUse)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

local Controllers = script.Parent.Controllers
local AmbienceView = require(Controllers.AmbienceView)
local BeastView = require(Controllers.BeastView)
local BedView = require(Controllers.BedView)
local BiomeControls = require(Controllers.BiomeControls)
local BiomeView = require(Controllers.BiomeView)
local CartControls = require(Controllers.CartControls)
local CartView = require(Controllers.CartView)
local Carry = require(Controllers.Carry)
local Audio = require(Controllers.Audio)
local ChatTags = require(Controllers.ChatTags)
local CollectionControls = require(Controllers.CollectionControls)
local CompanionControls = require(Controllers.CompanionControls)
local CompanionView = require(Controllers.CompanionView)
local EconomyControls = require(Controllers.EconomyControls)
local Effects = require(Controllers.Effects)
local GateView = require(Controllers.GateView)
local GiantControls = require(Controllers.GiantControls)
local GiantView = require(Controllers.GiantView)
local GiftControls = require(Controllers.GiftControls)
local GoalControls = require(Controllers.GoalControls)
local GuardView = require(Controllers.GuardView)
local Input = require(Controllers.Input)
local LandmarkView = require(Controllers.LandmarkView)
local MapPieceView = require(Controllers.MapPieceView)
local Moments = require(Controllers.Moments)
local NetClient = require(Controllers.NetClient)
local NightControls = require(Controllers.NightControls)
local NightView = require(Controllers.NightView)
local PajamasView = require(Controllers.PajamasView)
local PanelControls = require(Controllers.PanelControls)
local PeddlerControls = require(Controllers.PeddlerControls)
local PeddlerView = require(Controllers.PeddlerView)
local PenView = require(Controllers.PenView)
local PlotView = require(Controllers.PlotView)
local Poses = require(Controllers.Poses)
local ProgressControls = require(Controllers.ProgressControls)
local SceneryView = require(Controllers.SceneryView)
local SettingsControls = require(Controllers.SettingsControls)
local ShopControls = require(Controllers.ShopControls)
local Stands = require(Controllers.Stands)
local TreadmillView = require(Controllers.TreadmillView)
local TripControls = require(Controllers.TripControls)
local TutorialView = require(Controllers.TutorialView)
local WeatherView = require(Controllers.WeatherView)
local WildBeastView = require(Controllers.WildBeastView)
local WonderControls = require(Controllers.WonderControls)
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
	ShopControls,
	CollectionControls,
	CompanionControls,
	SettingsControls,
	GoalControls,
	WonderControls,
	NightControls,
	PeddlerControls,
	GiantControls,
	PanelControls,
	PenView,
	CompanionView,
	PajamasView,
	PlotView,
	BedView,
	TreadmillView,
	Poses,
	CartView,
	WildBeastView,
	GuardView,
	GateView,
	TutorialView,
	Stands,
	PeddlerView,
	BiomeView,
	MapPieceView,
	LandmarkView,
	AmbienceView,
	SceneryView,
	NightView,
	WeatherView,
	GiantView,
	Moments,
	GiftControls,
	Effects,
	Audio,
	ChatTags,
	App,
}

local localPlayer = Players.LocalPlayer
local assets = ReplicatedStorage:FindFirstChild("Assets")

-- The root part of the character of the player with that UserId, while it is in the world.
local function rootOf(userId: number): BasePart?
	local player = Players:GetPlayerByUserId(userId)
	local character = player and player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- Whether the window of the game has the focus: Roblox only tells when that changes, so nil until then.
local hasFocus: boolean? = nil
UserInputService.WindowFocused:Connect(function()
	hasFocus = true
end)
UserInputService.WindowFocusReleased:Connect(function()
	hasFocus = false
end)

-- Roblox would pick a button of its own with the backslash and with Select, any one of the screen: the
-- focus is UI/Focus's to give. The arrows and the d-pad still move it (decision D121).
GuiService.AutoSelectGuiEnabled = false

-- Where the player looked from when a film took the camera.
local ownView: CFrame? = nil

-- Puts the camera at `at` for a film, or gives it back as it was; false for who asked for less motion.
local function film(at: CFrame?): boolean
	local camera = Workspace.CurrentCamera
	if camera == nil or (at and GuiService.ReducedMotionEnabled) then
		return false
	end
	if at then
		ownView = ownView or CameraGlance.ownOf(camera)
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = at
	elseif ownView then
		camera.CFrame = ownView
		camera.CameraType = Enum.CameraType.Custom
		ownView = nil
	end
	return true
end

-- How long the server has to send what `bring` asks for.
local BRING_SECONDS = 3

-- Asks the server for the world around `place`. What does not come in time does not show.
local function bring(place: Vector3)
	task.spawn(function()
		local ok, problem = pcall(function()
			localPlayer:RequestStreamAroundAsync(place, BRING_SECONDS)
		end)
		if not ok then
			Log.warn("Main", `no world around {place}: {problem}`)
		end
	end)
end

-- What the controllers receive from outside; tests replace these with doubles. `Net.client`
-- waits here, before the lifecycle, for the remotes the server created.
local deps: ClientContext.ClientDeps = {
	net = Net.client(),
	-- The engine reads a player's input from the actions that hang from that Player.
	inputOwner = localPlayer,
	-- Not under the Player: the server would take them for actions of the game it does not know.
	interfaceOwner = ReplicatedStorage,
	-- The interface lives in the PlayerGui, which the engine creates with the player.
	guiRoot = localPlayer:WaitForChild("PlayerGui"),
	frame = RunService.PreRender,
	-- The blocks of the beasts are local parts in the world.
	worldRoot = Workspace,
	ownPosition = function()
		return Character.livingPosition(rootOf(localPlayer.UserId))
	end,
	cameraPosition = function()
		local camera = Workspace.CurrentCamera
		return if camera then camera.CFrame.Position else nil
	end,
	toScreen = function(point: Vector3): Vector2?
		local camera = Workspace.CurrentCamera
		local at = if camera then camera:WorldToScreenPoint(point) else Vector3.zero
		return if at.Z > 0 then Vector2.new(at.X, at.Y) else nil
	end,
	toCamera = function(point: Vector3): Vector3?
		local camera = Workspace.CurrentCamera
		return if camera then camera.CFrame:PointToObjectSpace(point) else nil
	end,
	film = film,
	glance = CameraGlance.look,
	bring = bring,
	rootOf = rootOf,
	players = function(): { [number]: Instance }
		local found: { [number]: Instance } = {}
		for _, player in Players:GetPlayers() do
			found[player.UserId] = player
		end
		return found
	end,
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
	-- Turned off and on again, the list stays folded until the player opens it.
	foldPlayerList = function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, true)
	end,
	creatures = Creatures,
	faces = CreatureFaces,
	treadmillModels = TreadmillModels,
	mapPieces = MapPieces,
	lighting = Lighting,
	-- It comes with the place: a script may colour a SurfaceAppearance, not give it its texture.
	pieceTint = assets and assets:FindFirstChildOfClass("SurfaceAppearance"),
	-- The pieces of a creature are only seen: a box is all their collision needs.
	createMeshPart = function(meshId: string): BasePart
		return AssetService:CreateMeshPartAsync(
			Content.fromUri(meshId),
			{ CollisionFidelity = Enum.CollisionFidelity.Box }
		)
	end,
	bringMesh = function(part: BasePart): boolean
		local came = true
		-- It returns at once for what the client already has.
		ContentProvider:PreloadAsync({ part }, function(_id: string, status: Enum.AssetFetchStatus)
			came = came and status == Enum.AssetFetchStatus.Success
		end)
		return came
	end,
	-- Of the ids alone it says that every one fails: it wants something that wears each picture.
	preload = function(ids: { string }): boolean
		local wearers: { Instance } = {}
		for _, id in ids do
			local wearer = Instance.new("Decal")
			wearer.Texture = id
			table.insert(wearers, wearer)
		end
		local came = true
		ContentProvider:PreloadAsync(wearers, function(_id: string, status: Enum.AssetFetchStatus)
			came = came and status == Enum.AssetFetchStatus.Success
		end)
		return came
	end,
	-- Asked by the client, so that each player sees their own price: Roblox may give a discount.
	priceOf = function(id: number, isPass: boolean): number?
		local kind = if isPass then Enum.InfoType.GamePass else Enum.InfoType.Product
		local price = MarketplaceService:GetProductInfoAsync(id, kind).PriceInRobux
		return if type(price) == "number" then price else nil
	end,
	productClosed = MarketplaceService.PromptProductPurchaseFinished,
	chatTagOf = function(userId: number): string?
		local player = Players:GetPlayerByUserId(userId)
		local tag = player and player:GetAttribute(ChatPrefix.TAG_ATTRIBUTE)
		return if type(tag) == "string" then tag else nil
	end,
	setChatPrefix = ChatPrefix.set,
	chat = ChatWindow,
	-- Only the level the player saved: Roblox tells no script the one it picks by itself.
	savedQuality = function(): number?
		local saved = UserSettings().GameSettings.SavedQualityLevel
		return if saved == Enum.SavedQualitySetting.Automatic then nil else saved.Value
	end,
	isFocused = function(): boolean?
		return hasFocus
	end,
	preferredInput = function()
		return UserInputService.PreferredInput
	end,
	onPreferredInput = function(listener: () -> ()): () -> ()
		local connection = UserInputService:GetPropertyChangedSignal("PreferredInput")
			:Connect(listener)
		return function()
			connection:Disconnect()
		end
	end,
	onInputUsed = InputUse.onUsed,
	onWindowBlur = InputUse.onWindowBlur,
	onInputTaken = InputUse.onTaken,
	onScreenKeyboard = InputUse.onScreenKeyboard,
	isResimulating = function(): boolean
		return RunService:IsResimulating()
	end,
	keyText = function(key: Enum.KeyCode): string
		return UserInputService:GetStringForKeyCode(key)
	end,
	keyImage = function(key: Enum.KeyCode): string
		return UserInputService:GetImageForKeyCode(key)
	end,
	select = function(object: GuiObject?)
		GuiService.SelectedObject = object
	end,
	selected = function(): GuiObject?
		return GuiService.SelectedObject
	end,
	invitePrompt = InvitePrompt.of(Players.LocalPlayer),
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
	ShopControls = ShopControls,
	CollectionControls = CollectionControls,
	CompanionControls = CompanionControls,
	SettingsControls = SettingsControls,
	GoalControls = GoalControls,
	WonderControls = WonderControls,
	NightControls = NightControls,
	PeddlerControls = PeddlerControls,
	GiantControls = GiantControls,
	PanelControls = PanelControls,
	PenView = PenView,
	CompanionView = CompanionView,
	PajamasView = PajamasView,
	PlotView = PlotView,
	BedView = BedView,
	TreadmillView = TreadmillView,
	Poses = Poses,
	CartView = CartView,
	WildBeastView = WildBeastView,
	GuardView = GuardView,
	GateView = GateView,
	TutorialView = TutorialView,
	Stands = Stands,
	PeddlerView = PeddlerView,
	BiomeView = BiomeView,
	MapPieceView = MapPieceView,
	LandmarkView = LandmarkView,
	AmbienceView = AmbienceView,
	SceneryView = SceneryView,
	NightView = NightView,
	WeatherView = WeatherView,
	GiantView = GiantView,
	Moments = Moments,
	GiftControls = GiftControls,
	Effects = Effects,
	Audio = Audio,
	ChatTags = ChatTags,
	App = App,
}

if GuardsConfig.Enabled then
	-- Only the mothers use it.
	CameraGlance.start()
end
Lifecycle.run(MODULES, deps, expected)
Log.info("Main", `client started with {#MODULES} modules`)
