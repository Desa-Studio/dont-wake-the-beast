--!strict
-- ClientHarness: boots the client's controllers against doubles, as Main does in the game, for the specs
-- of what sits on top of them. The server is a table of scripted answers, time is a FakeClock and frames
-- are fired by hand. The spec calls `jest.resetModules()` before `new` and `destroy` after each test.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local Workspace = game:GetService("Workspace")

local Signal = require(ReplicatedStorage.Packages.Signal)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local GameActions = require(ReplicatedStorage.Shared.Infra.GameActions)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local MapPiece = require(ReplicatedStorage.Shared.Types.MapPiece)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local TreadmillModel = require(ReplicatedStorage.Shared.Types.TreadmillModel)
local HarnessChat = require(ReplicatedStorage.Tests.client.HarnessChat)
local HarnessInput = require(ReplicatedStorage.Tests.client.HarnessInput)
local HarnessInvites = require(ReplicatedStorage.Tests.client.HarnessInvites)
local HarnessPeople = require(ReplicatedStorage.Tests.client.HarnessPeople)
local HarnessTroves = require(ReplicatedStorage.Tests.client.HarnessTroves)
local FakeClock = require(ReplicatedStorage.Tests.fakes.FakeClock)

-- Where the local character stands and where the camera is, unless a test moves them: off the
-- map of WorldLayout, far from every plot and biome.
local HERE = Vector3.new(3000, 3, 3000)
-- The UserId of the local player.
local LOCAL_USER_ID = 8000000001

export type Sent = { name: string, args: Context.ActionArgs, opId: string }

-- What the fake server answers to one action. Without one, an action is answered ok.
export type Answer = (args: Context.ActionArgs) -> unknown

export type Harness = {
	here: Vector3,
	ownPosition: Vector3?,
	clock: FakeClock.FakeClock,
	frame: Packages.Signal<number>,
	sent: { Sent },
	answers: { [string]: Answer },
	-- The root part of each player's character, by UserId, and how many times a controller
	-- looked one up.
	roots: { [number]: BasePart },
	lookups: number,
	-- What stands for the Player of each player, by UserId.
	players: { [number]: Instance },
	serverRoot: Folder,
	viewRoot: Folder,
	inputOwner: Folder,
	-- Where the client puts the actions of the interface.
	interfaceOwner: Folder,
	-- Where App and the screens that need it mount: nil unless a spec sets it before `boot`.
	guiRoot: Instance?,
	stateListener: ((payload: unknown) -> ())?,
	noticeListener: ((payload: unknown) -> ())?,
	-- The asset ids of the sounds Audio plays: none unless a spec sets them before `boot`.
	sounds: { [string]: string },
	-- Every call to `deps.setTouchControls`, in order.
	touchControls: { boolean },
	-- How many times the client folded Roblox's list of players.
	folds: number,
	-- The creatures that have a model of their own: none unless a spec sets them before `boot`.
	creatures: { [string]: Creature.Creature }?,
	-- How the part of a mesh is made: a plain part at once unless a spec sets it before `boot`.
	createMeshPart: ((meshId: string) -> BasePart)?,
	-- The pieces of the voxel map: none unless a spec sets them before `boot`.
	mapPieces: { [string]: MapPiece.MapPiece }?,
	-- The models of the treadmills, by level: none unless a spec sets them before `boot`.
	treadmillModels: { [number]: TreadmillModel.TreadmillModel }?,
	-- Whether the pictures asked for before they show came: they do at once unless a spec says otherwise.
	preload: ((ids: { string }) -> boolean)?,
	-- The light AmbienceView changes; without it, it does nothing.
	lighting: Lighting?,
	-- The Robux price of a product or a pass, as Roblox answers it: none until a spec sets it.
	priceOf: ((id: number, isPass: boolean) -> number?)?,
	-- The tag of each player in the chat, by UserId, and what the last `deps.setChatPrefix` was given.
	chatTags: { [number]: string },
	chatPrefix: ((userId: number, prefix: string) -> string?)?,
	-- The quality level saved on the device: nil, the automatic one, unless a spec sets it.
	savedQuality: number?,
	-- The device in use, which a spec changes with `setPreferredInput`, and who listens to it.
	preferredInput: Enum.PreferredInput,
	inputListeners: { [() -> ()]: boolean },
	isResimulating: boolean,
	-- Whether Roblox has a picture of each button of the gamepad.
	hasKeyImages: boolean,
	-- Who listens to what the player moves the interface with, and to the window losing the focus.
	useListeners: { [(kind: ClientContext.InputKind) -> ()]: boolean },
	blurListeners: { [() -> ()]: boolean },
	-- Who listens to the player pressing or moving anything of the game.
	takeListeners: { [() -> ()]: boolean },
	-- What has the focus of the gamepad.
	selected: GuiObject?,
	-- Roblox's chat window: whether it shows, whether Roblox lets the game open and close it yet, and
	-- where it was last put.
	chatOpen: boolean,
	chatReady: boolean,
	chatPlace: { atBottom: boolean, screen: Vector2, room: Vector2 }?,
	-- Where a point of the world is on the screen: unless a spec sets it, no two are near each other.
	toScreen: ((point: Vector3) -> Vector2?)?,
	invites: HarnessInvites.Invites,
	-- The UserId of the local player.
	userId: number,
	made: number,
	-- Cleans every trove made since `new`.
	letGo: () -> (),
}

local ClientHarness = {}

-- What the player does with their device: which one they use, its keys and the window.
ClientHarness.setPreferredInput = HarnessInput.setPreferredInput
ClientHarness.use = HarnessInput.use
ClientHarness.blur = HarnessInput.blur
ClientHarness.take = HarnessInput.take
ClientHarness.press = HarnessInput.press

function ClientHarness.new(): Harness
	local function folder(name: string): Folder
		local made = Instance.new("Folder")
		made.Name = name
		made.Parent = Workspace
		return made
	end
	local inputOwner = folder("HarnessInput")
	-- What the server puts under every Player (decision D61).
	GameActions.build().Parent = inputOwner
	return {
		here = HERE,
		ownPosition = HERE,
		clock = FakeClock.new(1000),
		frame = Signal.new(),
		sent = {},
		answers = {},
		roots = {},
		lookups = 0,
		players = {},
		serverRoot = folder("HarnessServer"),
		viewRoot = folder("HarnessView"),
		inputOwner = inputOwner,
		interfaceOwner = folder("HarnessInterface"),
		guiRoot = nil,
		stateListener = nil,
		noticeListener = nil,
		sounds = {},
		touchControls = {},
		folds = 0,
		chatTags = {},
		preferredInput = Enum.PreferredInput.KeyboardAndMouse,
		inputListeners = {},
		isResimulating = false,
		hasKeyImages = true,
		useListeners = {},
		blurListeners = {},
		takeListeners = {},
		chatOpen = false,
		chatReady = true,
		invites = HarnessInvites.new(),
		userId = LOCAL_USER_ID,
		made = 0,
		letGo = HarnessTroves.watch(),
	}
end

local function transportOf(harness: Harness): Context.ClientTransport
	return {
		invokeAction = function(name: string, args: Context.ActionArgs, opId: string): unknown
			table.insert(harness.sent, { name = name, args = args, opId = opId })
			local answer = harness.answers[name]
			return if answer then answer(args) else { ok = true, value = true }
		end,
		onState = function(listener: (payload: unknown) -> ())
			harness.stateListener = listener
			return function() end
		end,
		onNotice = function(listener: (payload: unknown) -> ())
			harness.noticeListener = listener
			return function() end
		end,
	}
end

-- A plain part named after its mesh: it stands in for the mesh part the engine would make.
local function plainPart(meshId: string): BasePart
	local part = Instance.new("Part")
	part.Name = meshId
	return part
end

-- The prices Roblox answers: those of `harness.priceOf` at the moment of asking.
local function pricesOf(harness: Harness): (id: number, isPass: boolean) -> number?
	return function(id: number, isPass: boolean): number?
		local priceOf = harness.priceOf
		return if priceOf then priceOf(id, isPass) else nil
	end
end

-- The fake clock, read when asked.
local function clockOf(harness: Harness): () -> number
	return function(): number
		return harness.clock:now()
	end
end

local function foldOf(harness: Harness): () -> ()
	return function()
		harness.folds += 1
	end
end

-- The tag a player shows in the chat, from the table of `harness`.
local function tagsOf(harness: Harness): (userId: number) -> string?
	return function(userId: number): string?
		return harness.chatTags[userId]
	end
end

-- The start of the names in the chat is what the client sets last.
local function chatPrefixOf(harness: Harness)
	return function(prefixOf: (userId: number, prefix: string) -> string?)
		harness.chatPrefix = prefixOf
	end
end

function ClientHarness.deps(harness: Harness): ClientContext.ClientDeps
	local device, now = HarnessInput.deviceOf(harness), clockOf(harness)
	return {
		savedQuality = device.savedQuality,
		preferredInput = device.preferredInput,
		isResimulating = device.isResimulating,
		onPreferredInput = device.onPreferredInput,
		keyText = device.keyText,
		keyImage = device.keyImage,
		select = device.select,
		selected = device.selected,
		invitePrompt = HarnessInvites.promptOf(harness.invites),
		onInputUsed = device.onInputUsed,
		onWindowBlur = device.onWindowBlur,
		onInputTaken = device.onInputTaken,
		chat = HarnessChat.of(harness),
		net = transportOf(harness),
		inputOwner = harness.inputOwner,
		interfaceOwner = harness.interfaceOwner,
		guiRoot = harness.guiRoot,
		frame = harness.frame,
		worldRoot = harness.viewRoot,
		ownPosition = function()
			return harness.ownPosition
		end,
		cameraPosition = function()
			return harness.here
		end,
		toScreen = device.toScreen,
		rootOf = HarnessPeople.rootsOf(harness),
		players = HarnessPeople.playersOf(harness),
		-- The client's clock and the one it shares with the server are the same fake clock.
		clock = now,
		serverTime = now,
		userId = LOCAL_USER_ID,
		sounds = harness.sounds,
		setTouchControls = device.setTouchControls,
		foldPlayerList = foldOf(harness),
		creatures = harness.creatures,
		mapPieces = harness.mapPieces,
		treadmillModels = harness.treadmillModels,
		lighting = harness.lighting,
		createMeshPart = harness.createMeshPart or plainPart,
		preload = harness.preload,
		priceOf = pricesOf(harness),
		chatTagOf = tagsOf(harness),
		setChatPrefix = chatPrefixOf(harness),
	}
end

-- Boots every client module but App, in the order of Main, and returns their context.
function ClientHarness.boot(harness: Harness): ClientContext.ClientContext
	local Client = StarterPlayer.StarterPlayerScripts.Client
	local modules: { Lifecycle.Module } = {
		require(Client.Controllers.NetClient),
		require(Client.State.ClientState),
		require(Client.Controllers.Input),
		require(Client.Controllers.BeastView),
		require(Client.Controllers.Carry),
		require(Client.Controllers.TripControls),
		require(Client.Controllers.EconomyControls),
		require(Client.Controllers.ProgressControls),
		require(Client.Controllers.CartControls),
		require(Client.Controllers.BiomeControls),
		require(Client.Controllers.ShopControls),
		require(Client.Controllers.CollectionControls),
		require(Client.Controllers.SettingsControls),
		require(Client.Controllers.GoalControls),
		require(Client.Controllers.WonderControls),
		require(Client.Controllers.NightControls),
		require(Client.Controllers.PanelControls),
		require(Client.Controllers.PenView),
		require(Client.Controllers.TreadmillView),
		require(Client.Controllers.Poses),
		require(Client.Controllers.CartView),
		require(Client.Controllers.WildBeastView),
		require(Client.Controllers.GateView),
		require(Client.Controllers.TutorialView),
		require(Client.Controllers.Stands),
		require(Client.Controllers.BiomeView),
		require(Client.Controllers.MapPieceView),
		require(Client.Controllers.LandmarkView),
		require(Client.Controllers.AmbienceView),
		require(Client.Controllers.SceneryView),
		require(Client.Controllers.NightView),
		require(Client.Controllers.Moments),
		require(Client.Controllers.GiftControls),
		require(Client.Controllers.Effects),
		require(Client.Controllers.Audio),
		require(Client.Controllers.ChatTags),
	}
	-- Reason: Lifecycle builds the context by name; these are the modules ClientContext lists.
	return Lifecycle.run(modules, ClientHarness.deps(harness)) :: any
end

-- A beast's model as the server builds it, `offset` studs from where the local character stands.
function ClientHarness.beast(harness: Harness, state: string, offset: Vector3): Model
	harness.made += 1
	local model = Instance.new("Model")
	model.Name = `test-beast-{harness.made}`
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Anchored = true
	body.Position = harness.here + offset
	body.Parent = model
	model.PrimaryPart = body
	model:SetAttribute("BeastId", model.Name)
	model:SetAttribute("Species", "meadow_common")
	model:SetAttribute("State", state)
	CollectionService:AddTag(model, "Beast")
	model.Parent = harness.serverRoot
	return model
end

-- The character root of the player `userId`, standing at `position`.
function ClientHarness.character(harness: Harness, userId: number, position: Vector3): BasePart
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Anchored = true
	root.CFrame = CFrame.new(position)
	root.Parent = harness.serverRoot
	harness.roots[userId] = root
	return root
end

-- Sends the local player's cargo the way the server's state sync would.
function ClientHarness.setCargo(harness: Harness, beastIds: { string })
	local listener = assert(harness.stateListener, "ClientHarness: ClientState is not listening")
	listener({ values = { cargo = beastIds }, cleared = {} })
end

-- Sends a notice about the local player's trip the way the server would.
function ClientHarness.notice(harness: Harness, payload: unknown)
	local listener = assert(harness.noticeListener, "ClientHarness: NetClient is not listening")
	listener(payload)
end

-- Lets the deferred engine signals run, then fires one frame long enough for a look of any controller.
function ClientHarness.check(harness: Harness)
	task.wait()
	harness.frame:Fire(BeastLook.ViewCheckSeconds)
end

-- Moves the fake time on by `seconds` and fires one short frame.
function ClientHarness.advance(harness: Harness, seconds: number)
	harness.clock:advance(seconds)
	harness.frame:Fire(1 / 60)
end

-- The names of the actions sent so far, in order.
function ClientHarness.sentNames(harness: Harness): { string }
	local names = {}
	for _, sent in harness.sent do
		table.insert(names, sent.name)
	end
	return names
end

function ClientHarness.destroy(harness: Harness)
	harness.letGo()
	-- Destroying the models takes their tags out of CollectionService.
	harness.serverRoot:Destroy()
	harness.viewRoot:Destroy()
	harness.inputOwner:Destroy()
	harness.interfaceOwner:Destroy()
end

return ClientHarness
