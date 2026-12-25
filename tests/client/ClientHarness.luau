--!strict
-- ClientHarness: boots the client's controllers against doubles, as Main does in the game, for the specs
-- of what sits on top of them. The server is a table of scripted answers, time is a FakeClock and frames
-- are fired by hand. The spec calls `jest.resetModules()` before `new` and `destroy` after each test.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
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
local HarnessModules = require(ReplicatedStorage.Tests.client.HarnessModules)
local HarnessPeople = require(ReplicatedStorage.Tests.client.HarnessPeople)
local HarnessTroves = require(ReplicatedStorage.Tests.client.HarnessTroves)
local FakeClock = require(ReplicatedStorage.Tests.fakes.FakeClock)

-- Where the local character stands and where the camera is, unless a test moves them: off the
-- map of WorldLayout, far from every plot and biome.
local HERE = Vector3.new(3000, 3, 3000)
local LOCAL_USER_ID = 8000000001 -- The local player.

export type Sent = { name: string, args: Context.ActionArgs, opId: string }

-- What the fake server answers to one action. Without one, an action is answered ok.
export type Answer = (args: Context.ActionArgs) -> unknown

export type Harness = {
	here: Vector3,
	ownPosition: Vector3?,
	clock: FakeClock.FakeClock,
	frame: Packages.Signal<number>,
	-- Each frame that was seen from elsewhere, and how much of the way there.
	glances: { { at: CFrame, share: number } },
	isGlancing: boolean,
	sent: { Sent },
	answers: { [string]: Answer },
	-- The root part of each player's character, by UserId, and how many times a controller
	-- looked one up.
	roots: { [number]: BasePart },
	lookups: number,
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
	folds: number,
	-- The creatures that have a model of their own: none unless a spec sets them before `boot`.
	creatures: { [string]: Creature.Creature }?,
	-- Where their eyes are: none either.
	faces: { [string]: Creature.Face }?,
	-- How the part of a mesh is made: a plain part at once unless a spec sets it before `boot`.
	createMeshPart: ((meshId: string) -> BasePart)?,
	-- Waits for the mesh of a part, and says whether it came: every one is there unless a spec sets it.
	bringMesh: ((part: BasePart) -> boolean)?,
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
	-- Fires as Roblox does when the prompt of a product closes: a UserId, the id and whether it was bought.
	productClosed: Packages.Signal<number, number, boolean>,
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
	keyboardListeners: { [(top: number?) -> ()]: boolean },
	-- What has the focus of the gamepad.
	selected: GuiObject?,
	-- Roblox's chat window: whether it shows, whether Roblox lets the game open and close it yet, and
	-- where it was last put.
	chatOpen: boolean,
	chatReady: boolean,
	chatPlace: { atBottom: boolean, screen: Vector2, room: Vector2 }?,
	-- Where a point of the world is on the screen: unless a spec sets it, no two are near each other.
	toScreen: ((point: Vector3) -> Vector2?)?,
	-- The same point as the camera has it: none unless a spec sets it.
	toCamera: ((point: Vector3) -> Vector3?)?,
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
		glances = {},
		isGlancing = false,
		productClosed = Signal.new(),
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
		keyboardListeners = {},
		chatOpen = false,
		chatReady = true,
		invites = HarnessInvites.new(),
		userId = LOCAL_USER_ID,
		made = 0,
		letGo = HarnessTroves.watch(),
	}
end

-- Keeps each frame that is seen from elsewhere.
local function glanceOf(harness: Harness): (at: CFrame?, share: number) -> ()
	return function(at, share)
		harness.isGlancing = at ~= nil
		if at then
			table.insert(harness.glances, { at = at, share = share })
		end
	end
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

-- Where the player of `harness` stands, whenever it is asked.
local function ownPositionOf(harness: Harness): () -> Vector3?
	return function()
		return harness.ownPosition
	end
end

-- Where the camera of `harness` is, whenever it is asked.
local function cameraOf(harness: Harness): () -> Vector3
	return function()
		return harness.here
	end
end

-- What Main gives the client. Its clock and the one it shares with the server are the same fake clock.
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
		onScreenKeyboard = device.onScreenKeyboard,
		chat = HarnessChat.of(harness),
		net = transportOf(harness),
		inputOwner = harness.inputOwner,
		interfaceOwner = harness.interfaceOwner,
		guiRoot = harness.guiRoot,
		frame = harness.frame,
		worldRoot = harness.viewRoot,
		ownPosition = ownPositionOf(harness),
		cameraPosition = cameraOf(harness),
		glance = glanceOf(harness),
		toScreen = device.toScreen,
		toCamera = device.toCamera,
		rootOf = HarnessPeople.rootsOf(harness),
		players = HarnessPeople.playersOf(harness),
		clock = now,
		serverTime = now,
		userId = LOCAL_USER_ID,
		sounds = harness.sounds,
		setTouchControls = device.setTouchControls,
		foldPlayerList = foldOf(harness),
		creatures = harness.creatures,
		faces = harness.faces,
		mapPieces = harness.mapPieces,
		treadmillModels = harness.treadmillModels,
		lighting = harness.lighting,
		createMeshPart = harness.createMeshPart or plainPart,
		bringMesh = harness.bringMesh,
		preload = harness.preload,
		priceOf = pricesOf(harness),
		productClosed = harness.productClosed,
		chatTagOf = tagsOf(harness),
		setChatPrefix = chatPrefixOf(harness),
	}
end

-- Boots every client module but App, in the order of Main, and returns their context.
function ClientHarness.boot(harness: Harness): ClientContext.ClientContext
	-- Reason: Lifecycle builds the context by name; these are the modules ClientContext lists.
	return Lifecycle.run(HarnessModules.all(), ClientHarness.deps(harness)) :: any
end

-- A beast's model as the server builds it, `offset` studs from where the local character stands; `bornAt`
-- says when it came to the world.
function ClientHarness.beast(
	harness: Harness,
	state: string,
	offset: Vector3,
	bornAt: number?
): Model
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
	model:SetAttribute("BornAt", bornAt)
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
