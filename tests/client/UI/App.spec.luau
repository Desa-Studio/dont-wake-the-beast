--!strict
-- Tests for App: it mounts the screens of `App.screens`, each in the ScreenGui of its layer.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Signal = require(ReplicatedStorage.Packages.Signal)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local Client = StarterPlayer.StarterPlayerScripts.Client
local UI = Client.UI
local LayersTypes = require(UI.Primitives.Layers)

type Handlers = LayersTypes.Handlers

-- A landscape phone: the Galaxy A06 the interface was checked on, in real pixels.
local PHONE = Vector2.new(705, 338)

local App: ClientContext.AppInterface
local Toast: typeof(require(UI.Primitives.Toast))
local Layers: typeof(require(UI.Primitives.Layers))
local Log: typeof(require(ReplicatedStorage.Shared.Infra.Log))
local guiRoot: Folder
local inputOwner: Folder
local frame: Packages.Signal<number>

local function depsWithoutFrame(root: Instance?): ClientContext.ClientDeps
	return {
		net = {
			invokeAction = function(): unknown
				return nil
			end,
			onState = function()
				return function() end
			end,
			onNotice = function()
				return function() end
			end,
		},
		inputOwner = inputOwner,
		guiRoot = root,
	}
end

local function depsWith(root: Instance?): ClientContext.ClientDeps
	local deps = depsWithoutFrame(root)
	return { net = deps.net, inputOwner = deps.inputOwner, guiRoot = root, frame = frame }
end

-- Boots App with the controllers and the state its screens use, in the order of Main.
local function bootClient(deps: ClientContext.ClientDeps)
	Lifecycle.run({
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
		require(Client.Controllers.CompanionControls),
		require(Client.Controllers.SettingsControls),
		require(Client.Controllers.GoalControls),
		require(Client.Controllers.WonderControls),
		require(Client.Controllers.NightControls),
		require(Client.Controllers.PeddlerControls),
		require(Client.Controllers.GiantControls),
		require(Client.Controllers.PanelControls),
		require(Client.Controllers.GiftControls),
		require(Client.Controllers.TutorialView),
		require(Client.Controllers.MapPieceView),
		App,
	}, deps)
end

local function layerOf(name: string): ScreenGui
	local layer = guiRoot:FindFirstChild(name)
	assert(layer and layer:IsA("ScreenGui"), `expected a ScreenGui named {name}`)
	return layer
end

local function screenNames(): { string }
	local names = {}
	for _, screen in App.screens do
		table.insert(names, screen.name)
	end
	return names
end

beforeEach(function()
	jest.resetModules()
	App = require(UI.App)
	Toast = require(UI.Primitives.Toast)
	Layers = require(UI.Primitives.Layers)
	Log = require(ReplicatedStorage.Shared.Infra.Log)
	guiRoot = Instance.new("Folder")
	guiRoot.Parent = ReplicatedStorage
	inputOwner = Instance.new("Folder")
	inputOwner.Parent = ReplicatedStorage
	frame = Signal.new()
end)

afterEach(function()
	guiRoot:Destroy()
	inputOwner:Destroy()
end)

local LAYER_NAMES: { [string]: string } = { edge = "Edge", hud = "Hud", panel = "Panel" }
table.freeze(LAYER_NAMES)

describe("App and the edge of the screen", function()
	it("tints it all under the HUD, also beyond a notch", function()
		bootClient(depsWith(guiRoot))
		local edge = layerOf("Edge")
		expect(edge.DisplayOrder).toBeLessThan(layerOf("Hud").DisplayOrder)
		expect(edge.ScreenInsets).toBe(Enum.ScreenInsets.None)
		expect(edge.ClipToDeviceSafeArea).toBe(false)
	end)
end)

describe("App", function()
	it("mounts every registered screen in the ScreenGui of its layer", function()
		bootClient(depsWith(guiRoot))

		for _, screen in App.screens do
			local layer = layerOf(LAYER_NAMES[screen.layer])
			expect(layer:FindFirstChild(screen.name, true)).never.toBeNil()
		end
		-- Panels draw over the HUD.
		expect(layerOf("Panel").DisplayOrder).toBeGreaterThan(layerOf("Hud").DisplayOrder)
	end)

	it("starts the one loop of Motion on the frame it is given", function()
		local Motion = require(UI.Motion)
		local start = jest.spyOn(Motion, "start")

		bootClient(depsWith(guiRoot))

		expect(start).toHaveBeenCalledTimes(1)
		expect(start).toHaveBeenCalledWith(frame)
	end)

	it("mounts the toast stack, so a toast reaches the player from anywhere", function()
		bootClient(depsWith(guiRoot))

		Toast.show("Welcome back", "info")

		local shown = false
		for _, descendant in guiRoot:GetDescendants() do
			shown = shown or (descendant:IsA("TextLabel") and descendant.Text == "Welcome back")
		end
		expect(shown).toBe(true)
	end)

	it("registers the gallery of pieces in Studio, and only there", function()
		local hasGallery = table.find(screenNames(), "Gallery") ~= nil

		expect(hasGallery).toBe(RunService:IsStudio())
	end)

	it("mounts nothing when it is given no place to mount", function()
		Lifecycle.run({ App }, depsWith(nil))

		expect(#guiRoot:GetChildren()).toBe(0)
		expect(#frame:GetConnections()).toBe(0)
	end)
end)

describe("App screens", function()
	it("registers the Capture button in the HUD", function()
		local layerOfCapture: string? = nil
		for _, screen in App.screens do
			if screen.name == "CaptureButton" then
				layerOfCapture = screen.layer
			end
		end

		expect(layerOfCapture).toBe("hud")
	end)

	it("registers the trip HUD after the Capture button", function()
		local trip =
			{ "CaptureButton", "SleepBar", "CalmButton", "SprintButton", "WeightIndicator" }
		local found: { string } = {}
		for _, screen in App.screens do
			if table.find(trip, screen.name) and screen.layer == "hud" then
				table.insert(found, screen.name)
			end
		end

		expect(found).toEqual(trip)
	end)
end)

describe("App layers", function()
	it("mounts every layer inside the safe area clear of Roblox's top bar", function()
		bootClient(depsWith(guiRoot))

		expect(layerOf("Hud").ScreenInsets).toBe(Enum.ScreenInsets.CoreUISafeInsets)
		expect(layerOf("Panel").ScreenInsets).toBe(Enum.ScreenInsets.CoreUISafeInsets)
	end)

	it("warns when it has a place to mount but no frame to animate", function()
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)

		bootClient(depsWithoutFrame(guiRoot))

		expect(warn).toHaveBeenCalledTimes(1)
		expect(layerOf("Panel")).never.toBeNil()
	end)

	it("shows every layer even while Roblox takes its time to talk about the chat", function()
		local deps = table.clone(depsWith(guiRoot)) :: any
		deps.chat = {
			-- As GetCore may do until Roblox's own scripts are ready.
			isOpen = coroutine.yield,
			setOpen = coroutine.yield,
			place = function() end,
		}

		task.spawn(bootClient, deps)

		expect(layerOf("Hud")).never.toBeNil()
		expect(layerOf("Panel")).never.toBeNil()
	end)

	it("keeps mounting the other screens when one fails to build", function()
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)
		jest.spyOn(Toast, "new").mockImplementation(function()
			error("the toast stack broke")
		end)

		bootClient(depsWith(guiRoot))

		expect(warn).toHaveBeenCalledWith("App", expect.stringContaining("Toasts"))
		local panel = layerOf("Panel")
		expect(panel:FindFirstChild("Gallery", true) ~= nil).toBe(RunService:IsStudio())
	end)
end)

-- Builds the gallery on a layer the size a landscape phone gives it, and returns the gallery,
-- the layer, the handlers of each button, by name, caught on their way to Layers.wire, and the context.
local function galleryOnPhone(): (
	ClientContext.ScreenHandle,
	Frame,
	{ [string]: Handlers },
	ClientContext.ClientContext
)
	local Gallery = require(UI.Gallery)
	local wire = jest.spyOn(Layers, "wire")
	local ctx = Lifecycle.run({ require(Client.Controllers.Input), App }, depsWith(nil))
	local screen = Instance.new("ScreenGui")
	screen.Parent = guiRoot
	local layer = Instance.new("Frame")
	layer.Size = UDim2.fromOffset(PHONE.X / App.scaleFor(PHONE), PHONE.Y / App.scaleFor(PHONE))
	layer.Parent = screen
	local gallery = Gallery.build(layer, ctx)
	local handlers: { [string]: Handlers } = {}
	for _, call in wire.mock.calls do
		handlers[call[1].Name] = call[3]
	end
	return gallery, layer, handlers, ctx
end

local function isInside(piece: GuiObject, layer: GuiObject): boolean
	local from, to = piece.AbsolutePosition, piece.AbsolutePosition + piece.AbsoluteSize
	local min, max = layer.AbsolutePosition, layer.AbsolutePosition + layer.AbsoluteSize
	return from.X >= min.X and from.Y >= min.Y and to.X <= max.X and to.Y <= max.Y
end

describe("Gallery on a phone", function()
	it("fits its launcher and its open window inside a landscape phone", function()
		local gallery, layer, handlers = galleryOnPhone()
		local launcher = gallery.instance:FindFirstChild("Launcher", true)
		local window = gallery.instance:FindFirstChild("Window", true)
		assert(launcher and launcher:IsA("GuiObject"), "expected a GuiObject named Launcher")
		assert(window and window:IsA("GuiObject"), "expected a GuiObject named Window")

		Stage.still(layer)
		expect(isInside(launcher, layer)).toBe(true)
		handlers.Launcher.activate(nil)
		Stage.still(layer)
		expect(isInside(window, layer)).toBe(true)
	end)

	it("hides its launcher while its window is open, so it never draws over it", function()
		local gallery, _, handlers = galleryOnPhone()
		local launcher = gallery.instance:FindFirstChild("Launcher", true)
		assert(launcher and launcher:IsA("GuiObject"), "expected a GuiObject named Launcher")

		handlers.Launcher.activate(nil)
		expect(launcher.Visible).toBe(false)

		handlers.Close.activate(nil)
		expect(launcher.Visible).toBe(true)
	end)

	it("closes with the key that goes back, as the panels do", function()
		local gallery, _, handlers, ctx = galleryOnPhone()
		local launcher = gallery.instance:FindFirstChild("Launcher", true)
		assert(launcher and launcher:IsA("GuiObject"), "expected a GuiObject named Launcher")
		handlers.Launcher.activate(nil)

		local began: any = ctx.Input.InterfaceBegan
		began:Fire("Back")

		expect(launcher.Visible).toBe(true)
	end)
end)

describe("Gallery", function()
	it("shows every piece and leaves nothing behind when it is destroyed", function()
		local Gallery = require(UI.Gallery)
		local Motion = require(UI.Motion)
		local ctx = Lifecycle.run({ require(Client.Controllers.Input), App }, depsWith(nil))

		local gallery = Gallery.build(guiRoot, ctx)

		for _, name in { "Button", "Window", "Label", "ProgressBar", "ItemSlot", "Icon" } do
			expect(gallery.instance:FindFirstChild(name, true)).never.toBeNil()
		end
		expect(Motion.activeCount()).toBeGreaterThan(0)

		gallery.destroy()

		expect(#guiRoot:GetChildren()).toBe(0)
		expect(Motion.activeCount()).toBe(0)
	end)
end)
