--!strict
-- CalmButton: the HUD button that calms the carried beasts or, with empty arms, helps the nearest
-- carrier (decision D58), with the charges left. A bar over it fills over the Calm in progress.
-- It belongs to the Calm action of Input, so a touch goes the same way as the key and the
-- gamepad. It sits over the Sprint button, clear of Roblox's jump button on touch.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Button = require(script.Parent.Parent.Primitives.Button)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local ProgressBar = require(script.Parent.Parent.Primitives.ProgressBar)
local Theme = require(script.Parent.Parent.Theme)
local CaptureButton = require(script.Parent.CaptureButton)

type ClientContext = ClientContext.ClientContext

local NAME = "CalmButton"
local CALM_TEXT = "Calm"
local HELP_TEXT = "Help"
local ICON = "Calm"
local CALM_THEME = "green"
local HELP_THEME = "blue"
local STYLE: Theme.ButtonStyle = "Stud"
local SIZES = Theme.Sizes
local BUTTON_SIZE = SIZES.Buttons[STYLE].Size
local BAR_SIZE = SIZES.Bar.Size
local GAP = SIZES.TripButtons.Gap
-- How far above the bottom of the corner it sits: over Capture and Sprint.
local RISE = CaptureButton.height + GAP + BUTTON_SIZE.Y + GAP

local CalmButton = {}

-- The frame that holds the button and the bar of the Calm, in the bottom-right corner.
local function buildRoot(): Frame
	local root = Layers.frame(NAME, nil)
	root.AnchorPoint = Vector2.new(1, 1)
	local width = math.max(BUTTON_SIZE.X, BAR_SIZE.X)
	root.Size = UDim2.fromOffset(width, BUTTON_SIZE.Y + SIZES.CaptureButton.Gap + BAR_SIZE.Y)
	return root
end

-- The button and the bar of the Calm inside `root`, owned by `trove`.
local function buildPieces(root: Frame, trove: Packages.Trove): (Button.Handle, ProgressBar.Handle)
	local button = Button.new(root, {
		text = CALM_TEXT,
		theme = CALM_THEME,
		style = STYLE,
		icon = ICON,
		-- Input's Calm action takes the press; a tap alone does nothing more.
		onActivated = function() end,
	})
	Layers.own(trove, button)
	button.instance.AnchorPoint = Vector2.new(0.5, 1)
	button.instance.Position = UDim2.fromScale(0.5, 1)
	local bar = ProgressBar.new(root, { tone = "calm" })
	Layers.own(trove, bar)
	bar.instance.AnchorPoint = Vector2.new(0.5, 0)
	bar.instance.Position = UDim2.fromScale(0.5, 0)
	bar.instance.Visible = false
	return button, bar
end

-- Writes what the button offers after the trip state: Calm for the own cargo, Help for the
-- nearest carrier with empty arms, and off with no charges or nothing to calm. A Calm in progress
-- keeps it on, since pressing it then cancels.
local function refresh(button: Button.Handle, trip: ClientContext.TripControlsController)
	local charges = trip.calmCharges()
	local carrying = #trip.cargo() > 0
	local helping = not carrying and trip.helpTarget() ~= nil
	button.setText(`{if helping then HELP_TEXT else CALM_TEXT} x{charges}`)
	button.setTheme(if helping then HELP_THEME else CALM_THEME)
	local idle = charges < 1 or not (carrying or helping)
	button.setDisabled(trip.calm() == nil and idle)
end

-- Fills the bar over the Calm in progress, measured on the clock shared with the server.
local function showCalm(bar: ProgressBar.Handle, ctx: ClientContext)
	local calm = ctx.TripControls.calm()
	local serverTime = ctx.deps.serverTime
	bar.instance.Visible = calm ~= nil
	if calm and serverTime then
		local started = calm.endsAt - TripConfig.CalmSeconds
		bar.setValue((serverTime() - started) / TripConfig.CalmSeconds)
	end
end

-- Builds the button under `parent`, the root of the HUD, and returns its handle.
function CalmButton.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(buildRoot())
	local button, bar = buildPieces(root, trove)
	local trip = ctx.TripControls
	local function update()
		refresh(button, trip)
		showCalm(bar, ctx)
	end
	local function place()
		local bottom = CaptureButton.bottomOf(ctx.deps.guiRoot, parent) + RISE
		root.Position = UDim2.new(1, -SIZES.CaptureButton.Margin, 1, -bottom)
	end
	ctx.Input.bindButton("Calm", button.instance)
	trove:Connect(trip.CalmChargesChanged, update)
	trove:Connect(trip.HelpTargetChanged, update)
	trove:Connect(trip.CalmChanged, update)
	trove:Connect(trip.CargoChanged, function()
		update()
		place()
	end)
	local frame = ctx.deps.frame
	if frame then
		trove:Connect(frame, function()
			if trip.calm() then
				showCalm(bar, ctx)
			end
		end)
	end
	-- The touch controls may have come or moved since the last look; Capture looks again here too.
	trove:Connect(ctx.Carry.CapturableChanged, place)
	trove:Connect(UserInputService:GetPropertyChangedSignal("PreferredInput"), place)
	update()
	place()
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return CalmButton
