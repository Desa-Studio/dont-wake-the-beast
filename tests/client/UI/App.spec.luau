--!strict
-- Tests for App: it mounts the screens of `App.screens`, each in the ScreenGui of its layer.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Signal = require(ReplicatedStorage.Packages.Signal)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI

local App: Context.AppInterface
local Toast: typeof(require(UI.Primitives.Toast))
local guiRoot: Folder
local frame: Packages.Signal<number>

local function depsWith(root: Instance?): Context.ClientDeps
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
		guiRoot = root,
		frame = frame,
	}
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
	guiRoot = Instance.new("Folder")
	guiRoot.Parent = ReplicatedStorage
	frame = Signal.new()
end)

afterEach(function()
	guiRoot:Destroy()
end)

describe("App", function()
	it("mounts every registered screen in the ScreenGui of its layer", function()
		Lifecycle.run({ App }, depsWith(guiRoot))

		for _, screen in App.screens do
			local layer = layerOf(if screen.layer == "hud" then "Hud" else "Panel")
			expect(layer:FindFirstChild(screen.name, true)).never.toBeNil()
		end
		-- Panels draw over the HUD.
		expect(layerOf("Panel").DisplayOrder).toBeGreaterThan(layerOf("Hud").DisplayOrder)
	end)

	it("starts the one loop of Motion on the frame it is given", function()
		Lifecycle.run({ App }, depsWith(guiRoot))

		expect(#frame:GetConnections()).toBe(1)
	end)

	it("mounts the toast stack, so a toast reaches the player from anywhere", function()
		Lifecycle.run({ App }, depsWith(guiRoot))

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

describe("Gallery", function()
	it("shows every piece and leaves nothing behind when it is destroyed", function()
		local Gallery = require(UI.Gallery)
		local Motion = require(UI.Motion)
		local ctx = Lifecycle.run({ App }, depsWith(nil))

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
