--!strict
-- App: mounts the screens of the interface, each in the ScreenGui of its layer, scales every
-- layer to the screen and starts the loop that animates the pieces.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Gallery = require(script.Parent.Gallery)
local Motion = require(script.Parent.Motion)
local Toast = require(script.Parent.Primitives.Toast)
local Theme = require(script.Parent.Theme)

type ClientContext = Context.ClientContext
type Screen = Context.Screen

type LayerSpec = { read Name: string, read Order: number }

-- A layer as mounted: its ScreenGui and the root the screens hang from, which is what scales.
type Layer = { gui: ScreenGui, root: Frame, scale: UIScale }

local SIZES = Theme.Sizes
-- The ScreenGui of each layer and its place in the drawing order: panels go over the HUD.
local LAYERS: { [string]: LayerSpec } = {
	hud = table.freeze({ Name = "Hud", Order = 10 }),
	panel = table.freeze({ Name = "Panel", Order = 20 }),
}
table.freeze(LAYERS)

-- The only place where a screen is registered, in the order in which a layer mounts them.
local screens: { Screen } = {
	{
		name = "Toasts",
		layer = "panel",
		build = function(parent: Instance, _ctx: ClientContext): Context.ScreenHandle
			return Toast.new(parent, {})
		end,
	},
}
if RunService:IsStudio() then
	-- A development tool: it never reaches a published server.
	local gallery: Screen = { name = "Gallery", layer = "panel", build = Gallery.build }
	table.insert(screens, gallery)
end
table.freeze(screens)

local App = {}

App.name = "App"
App.screens = screens

local context: ClientContext
-- Everything App mounted.
local mounted = Trove.new()

-- How much of the reference screen fits in `size`, within the limits of the Theme. The pieces
-- are measured in pixels of the reference screen, so a whole layer scales at once.
local function scaleFor(size: Vector2): number
	if size.X <= 0 or size.Y <= 0 then
		return 1
	end
	local fit = math.min(size.X / SIZES.Reference.X, size.Y / SIZES.Reference.Y)
	return math.clamp(fit, SIZES.MinScale, SIZES.MaxScale)
end

-- Keeps the root of a layer covering its ScreenGui whatever its scale.
local function fit(layer: Layer)
	local factor = scaleFor(layer.gui.AbsoluteSize)
	layer.scale.Scale = factor
	layer.root.Size = UDim2.fromScale(1 / factor, 1 / factor)
end

local function buildLayer(spec: LayerSpec): Layer
	local gui: ScreenGui = mounted:Add(Instance.new("ScreenGui"))
	gui.Name = spec.Name
	gui.DisplayOrder = spec.Order
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	local root = Instance.new("Frame")
	root.Name = "Root"
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Parent = root
	root.Parent = gui
	local layer: Layer = { gui = gui, root = root, scale = scale }
	fit(layer)
	mounted:Connect(gui:GetPropertyChangedSignal("AbsoluteSize"), function()
		fit(layer)
	end)
	return layer
end

-- Stores dependencies and creates state. Must not yield.
function App.init(ctx: ClientContext)
	context = ctx
end

-- Mounts every screen under `deps.guiRoot` and starts Motion on `deps.frame`. Without a place
-- to mount, as in the test of a controller, it does nothing.
function App.start()
	local guiRoot = context.deps.guiRoot
	if guiRoot == nil then
		return
	end
	if context.deps.frame then
		Motion.start(context.deps.frame)
	end
	local layers: { [string]: Layer } = {}
	for name, spec in LAYERS do
		layers[name] = buildLayer(spec)
	end
	for _, screen in screens do
		local handle = screen.build(layers[screen.layer].root, context)
		mounted:Add(function()
			handle.destroy()
		end)
	end
	for _, layer in layers do
		layer.gui.Parent = guiRoot
	end
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local app: Context.AppInterface = App

return app
