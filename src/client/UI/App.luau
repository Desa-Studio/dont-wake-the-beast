--!strict
-- App: mounts the screens of the interface, each in the ScreenGui of its layer, scales every
-- layer to the screen and starts the loop that animates the pieces.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Focus = require(script.Parent.Focus)
local Gallery = require(script.Parent.Gallery)
local Announcement = require(script.Parent.Hud.Announcement)
local BarrierHint = require(script.Parent.Hud.BarrierHint)
local BeastArrow = require(script.Parent.Hud.BeastArrow)
local CalmButton = require(script.Parent.Hud.CalmButton)
local CaptureButton = require(script.Parent.Hud.CaptureButton)
local CartHud = require(script.Parent.Hud.CartHud)
local ChatRoom = require(script.Parent.Hud.ChatRoom)
local CoinsCounter = require(script.Parent.Hud.CoinsCounter)
local DangerEdge = require(script.Parent.Hud.DangerEdge)
local DangerOrder = require(script.Parent.Hud.DangerOrder)
local DeliveryScene = require(script.Parent.Hud.DeliveryScene)
local EnergyDrinkButton = require(script.Parent.Hud.EnergyDrinkButton)
local GiantBar = require(script.Parent.Hud.GiantBar)
local GoalLine = require(script.Parent.Hud.GoalLine)
local LegendaryScene = require(script.Parent.Hud.LegendaryScene)
local LoadingCover = require(script.Parent.Hud.LoadingCover)
local GuardBehind = require(script.Parent.Hud.GuardBehind)
local HudLayout = require(script.Parent.Hud.HudLayout)
local InviteOffer = require(script.Parent.Hud.InviteOffer)
local NightClock = require(script.Parent.Hud.NightClock)
local PanelButtons = require(script.Parent.Hud.PanelButtons)
local RebirthMeter = require(script.Parent.Hud.RebirthMeter)
local RebirthScene = require(script.Parent.Hud.RebirthScene)
local SecondChanceButton = require(script.Parent.Hud.SecondChanceButton)
local SleepBar = require(script.Parent.Hud.SleepBar)
local SpeedCounter = require(script.Parent.Hud.SpeedCounter)
local SprintButton = require(script.Parent.Hud.SprintButton)
local TopToasts = require(script.Parent.Hud.TopToasts)
local TrainBubble = require(script.Parent.Hud.TrainBubble)
local TrainingGoal = require(script.Parent.Hud.TrainingGoal)
local TreadmillPrompt = require(script.Parent.Hud.TreadmillPrompt)
local TutorialHint = require(script.Parent.Hud.TutorialHint)
local TripNews = require(script.Parent.Hud.TripNews)
local WelcomeBack = require(script.Parent.Hud.WelcomeBack)
local WonderNotice = require(script.Parent.Hud.WonderNotice)
local ZoneName = require(script.Parent.Hud.ZoneName)
local Motion = require(script.Parent.Motion)
local BiomesPanel = require(script.Parent.Panels.BiomesPanel)
local CodesPanel = require(script.Parent.Panels.CodesPanel)
local CollectionPanel = require(script.Parent.Panels.CollectionPanel)
local FullPenPrompt = require(script.Parent.Panels.FullPenPrompt)
local MorePanel = require(script.Parent.Panels.MorePanel)
local PeddlerPanel = require(script.Parent.Panels.PeddlerPanel)
local PenPanel = require(script.Parent.Panels.PenPanel)
local RebirthPanel = require(script.Parent.Panels.RebirthPanel)
local SettingsPanel = require(script.Parent.Panels.SettingsPanel)
local ShopPanel = require(script.Parent.Panels.ShopPanel)
local UpgradesPanel = require(script.Parent.Panels.UpgradesPanel)
local KeyHint = require(script.Parent.Primitives.KeyHint)
local Window = require(script.Parent.Primitives.Window)
local Theme = require(script.Parent.Theme)
local CatchTag = require(script.Parent.World.CatchTag)
local DeliveryTag = require(script.Parent.World.DeliveryTag)
local HelpMarks = require(script.Parent.World.HelpMarks)
local PlotLabels = require(script.Parent.World.PlotLabels)
local WeightIndicator = require(script.Parent.World.WeightIndicator)

type ClientContext = ClientContext.ClientContext
type Screen = ClientContext.Screen

type LayerSpec = { read Name: string, read Order: number, read Insets: Enum.ScreenInsets }

-- A layer as mounted: what covers the screen, which is a ScreenGui in the game, and the root the
-- screens hang from, which is what scales.
type Layer = { gui: GuiBase2d, root: Frame, scale: UIScale }

local SCOPE = "App"
local SIZES = Theme.Sizes
-- Clear of the notch and of Roblox's own top bar buttons, which DeviceSafeInsets is not.
local CLEAR = Enum.ScreenInsets.CoreUISafeInsets
-- The ScreenGui of each layer and its place in the drawing order: what tints the whole screen, the HUD
-- over it and the panels over both.
local LAYERS: { [string]: LayerSpec } = {
	edge = table.freeze({ Name = "Edge", Order = 5, Insets = Enum.ScreenInsets.None }),
	hud = table.freeze({ Name = "Hud", Order = 10, Insets = CLEAR }),
	panel = table.freeze({ Name = "Panel", Order = 20, Insets = CLEAR }),
}
table.freeze(LAYERS)

-- The root of the HUD, which App mounts first: the toasts stay clear of what shows there.
local hud: Instance? = nil

local function buildToasts(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	return TopToasts.build(parent, hud or parent, ctx)
end

local function buildScene(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	return LegendaryScene.build(parent, hud or parent, ctx)
end

local function buildPremiere(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	return DeliveryScene.build(parent, hud or parent, ctx)
end

local function buildReborn(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	return RebirthScene.build(parent, hud or parent, ctx)
end

-- The only place where a screen is registered, in the order in which a layer mounts them.
local screens: { Screen } = {
	{ name = "CaptureButton", layer = "hud", build = CaptureButton.build },
	{ name = "SleepBar", layer = "hud", build = SleepBar.build },
	{ name = "CalmButton", layer = "hud", build = CalmButton.build },
	{ name = "SprintButton", layer = "hud", build = SprintButton.build },
	{ name = "WeightIndicator", layer = "hud", build = WeightIndicator.build },
	{ name = "BeastArrow", layer = "hud", build = BeastArrow.build },
	{ name = "HelpMarks", layer = "hud", build = HelpMarks.build },
	{ name = "CatchTag", layer = "hud", build = CatchTag.build },
	{ name = "PlotLabels", layer = "hud", build = PlotLabels.build },
	{ name = "CoinsCounter", layer = "hud", build = CoinsCounter.build },
	{ name = "PanelButtons", layer = "hud", build = PanelButtons.build },
	{ name = "WelcomeBack", layer = "hud", build = WelcomeBack.build },
	{ name = "SpeedCounter", layer = "hud", build = SpeedCounter.build },
	{ name = "TreadmillPrompt", layer = "hud", build = TreadmillPrompt.build },
	{ name = "TrainingGoal", layer = "hud", build = TrainingGoal.build },
	{ name = "TrainBubble", layer = "hud", build = TrainBubble.build },
	{ name = "EnergyDrinkButton", layer = "hud", build = EnergyDrinkButton.build },
	{ name = "CartHud", layer = "hud", build = CartHud.build },
	{ name = "BarrierHint", layer = "hud", build = BarrierHint.build },
	{ name = "Announcement", layer = "hud", build = Announcement.build },
	-- After the banner: a signal calls the last one first, and the banner is silent while the film tells.
	{ name = "LegendaryScene", layer = "edge", build = buildScene },
	{ name = "DeliveryTag", layer = "hud", build = DeliveryTag.build },
	-- After the tag, for the same reason: a premiere is told once.
	{ name = "DeliveryScene", layer = "edge", build = buildPremiere },
	{ name = "RebirthScene", layer = "edge", build = buildReborn },
	{ name = "SecondChanceButton", layer = "hud", build = SecondChanceButton.build },
	{ name = "GuardBehind", layer = "edge", build = GuardBehind.build },
	{ name = "DangerEdge", layer = "edge", build = DangerEdge.build },
	{ name = "DangerOrder", layer = "hud", build = DangerOrder.build },
	{ name = "WonderNotice", layer = "hud", build = WonderNotice.build },
	{ name = "ZoneName", layer = "hud", build = ZoneName.build },
	-- After what goes before it, in the same place.
	{ name = "TutorialHint", layer = "hud", build = TutorialHint.build },
	{ name = "GoalLine", layer = "hud", build = GoalLine.build },
	{ name = "InviteOffer", layer = "hud", build = InviteOffer.build },
	{ name = "RebirthMeter", layer = "hud", build = RebirthMeter.build },
	{ name = "TripNews", layer = "hud", build = TripNews.build },
	{ name = "NightClock", layer = "hud", build = NightClock.build },
	{ name = "GiantBar", layer = "hud", build = GiantBar.build },
	-- The panels go before the toasts, so a toast shows over an open panel.
	{ name = "PenPanel", layer = "panel", build = PenPanel.build },
	{ name = "UpgradesPanel", layer = "panel", build = UpgradesPanel.build },
	{ name = "FullPenPrompt", layer = "panel", build = FullPenPrompt.build },
	{ name = "RebirthPanel", layer = "panel", build = RebirthPanel.build },
	{ name = "BiomesPanel", layer = "panel", build = BiomesPanel.build },
	{ name = "ShopPanel", layer = "panel", build = ShopPanel.build },
	{ name = "CollectionPanel", layer = "panel", build = CollectionPanel.build },
	{ name = "CodesPanel", layer = "panel", build = CodesPanel.build },
	{ name = "SettingsPanel", layer = "panel", build = SettingsPanel.build },
	{ name = "PeddlerPanel", layer = "panel", build = PeddlerPanel.build },
	{ name = "MorePanel", layer = "panel", build = MorePanel.build },
	{ name = "Toasts", layer = "panel", build = buildToasts },
	-- Over all the layers since before the client (src/first): this says when it goes up.
	{ name = "LoadingCover", layer = "edge", build = LoadingCover.build },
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
function App.scaleFor(size: Vector2): number
	if size.X <= 0 or size.Y <= 0 then
		return 1
	end
	local fit = math.min(size.X / SIZES.Reference.X, size.Y / SIZES.Reference.Y)
	return math.clamp(fit, SIZES.MinScale, SIZES.MaxScale)
end

-- Keeps the root of a layer covering its ScreenGui whatever its scale.
local function fit(layer: Layer)
	local factor = App.scaleFor(layer.gui.AbsoluteSize)
	layer.scale.Scale = factor
	layer.root.Size = UDim2.fromScale(1 / factor, 1 / factor)
end

-- What covers the screen for a layer: a ScreenGui or, inside `guiRoot` when it is a piece of the
-- interface itself, a frame as large as it. A test mounts App that way on the screen of any device.
local function buildGui(spec: LayerSpec, guiRoot: Instance): GuiBase2d
	if guiRoot:IsA("GuiObject") then
		local area: Frame = mounted:Add(Instance.new("Frame"))
		area.BackgroundTransparency = 1
		area.Size = UDim2.fromScale(1, 1)
		area.ZIndex = spec.Order
		return area
	end
	local gui: ScreenGui = mounted:Add(Instance.new("ScreenGui"))
	gui.DisplayOrder = spec.Order
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ScreenInsets = spec.Insets
	gui.ClipToDeviceSafeArea = spec.Insets ~= Enum.ScreenInsets.None
	return gui
end

local function buildLayer(spec: LayerSpec, guiRoot: Instance): Layer
	local gui = buildGui(spec, guiRoot)
	gui.Name = spec.Name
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

-- Shows the HUD, all of it at once, when the player's data comes: until then its buttons would be there for a
-- moment, with nothing in them, and go. Takes that of a phone away while a panel is open: it covers nearly all
-- of it, and what would stick out around it is only noise.
local function showHud(layer: Layer)
	local function look()
		local isOpen = context.PanelControls.current() ~= nil
		local shows = context.ClientState.get("coins") ~= nil
			and not (isOpen and HudLayout.isCompact(layer.root))
		local gui = layer.gui
		if gui:IsA("ScreenGui") then
			gui.Enabled = shows
		elseif gui:IsA("GuiObject") then
			gui.Visible = shows
		end
		if not shows then
			-- A finger may be on its button, which would go on asking for a Calm with nothing to see.
			context.Input.release("Calm")
		end
	end
	mounted:Connect(context.PanelControls.Changed, function(panel: ClientContext.PanelName?)
		-- A window that opens first reads which button to give the focus back to.
		if panel then
			task.defer(look)
		else
			look()
		end
	end)
	mounted:Connect(layer.gui:GetPropertyChangedSignal("AbsoluteSize"), look)
	mounted:Connect(context.ClientState.changed("coins"), look)
	look()
end

-- Stores dependencies and creates state. Must not yield.
function App.init(ctx: ClientContext)
	context = ctx
end

-- Builds one screen in its layer. A screen that throws is left out with a warning, so one broken
-- screen does not take the rest of the interface down with it.
local function mount(screen: Screen, layer: Layer)
	local built, result = pcall(screen.build, layer.root, context)
	if not built then
		Log.warn(SCOPE, `the screen {screen.name} failed to build: {result}`)
		return
	end
	mounted:Add(function()
		result.destroy()
	end)
end

-- Mounts every screen under `deps.guiRoot` and starts Motion on `deps.frame`. Without a place
-- to mount, as in the test of a controller, it does nothing.
function App.start()
	local guiRoot = context.deps.guiRoot
	if guiRoot == nil then
		return
	end
	local frame = context.deps.frame
	if frame then
		local stopMotion = Motion.start(frame)
		mounted:Add(function()
			stopMotion()
		end)
	else
		Log.warn(SCOPE, "no frame signal: nothing in the interface will spin or pulse")
	end
	-- Before the windows are built: each takes one.
	Window.setBackHint(function(closeButton: GuiObject)
		return KeyHint.new(closeButton, context, "Back")
	end)
	local layers: { [string]: Layer } = {}
	for name, spec in LAYERS do
		layers[name] = buildLayer(spec, guiRoot)
	end
	hud = layers.hud.root
	for _, screen in screens do
		mount(screen, layers[screen.layer])
	end
	for _, layer in layers do
		layer.gui.Parent = guiRoot
	end
	Focus.follow(context, layers.hud.root, guiRoot, mounted)
	-- After Focus: a signal calls the last one first, and the focus goes back to a HUD that is there.
	showHud(layers.hud)
	-- Last: asking Roblox about its chat may yield.
	ChatRoom.follow(layers.hud.root, context, mounted)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local app: ClientContext.AppInterface = App

return app
