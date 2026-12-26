--!strict
-- CaptureButton: the HUD button that captures the beast in reach, with a bar over it that fills
-- over the hold, and a ring that does the same around it, which a finger on the button leaves in
-- sight. It shows only while Carry has something to capture. The button belongs to the
-- Capture action of Input, so a touch goes the same way as E and ButtonX. On a touch screen it
-- sits above Roblox's jump button, which holds the bottom-right corner there, and on a phone's
-- layer always, clear of the Sprint tile. A refusal the player should hear about shows as a toast,
-- as a tip when the press was only too short, and CaptureLock paints the button for a beast of a closed biome.
-- CaptureGesture shows on it that it is held.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local CaptureRules = require(ReplicatedStorage.Shared.Rules.CaptureRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Button = require(script.Parent.Parent.Primitives.Button)
local KeyHint = require(script.Parent.Parent.Primitives.KeyHint)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local ProgressBar = require(script.Parent.Parent.Primitives.ProgressBar)
local Toast = require(script.Parent.Parent.Primitives.Toast)
local Refusal = require(script.Parent.Parent.Refusal)
local Theme = require(script.Parent.Parent.Theme)
local CaptureGesture = require(script.Parent.CaptureGesture)
local CaptureLock = require(script.Parent.CaptureLock)
local CaptureRing = require(script.Parent.CaptureRing)
local HudLayout = require(script.Parent.HudLayout)
local HudPieces = require(script.Parent.HudPieces)

type ClientContext = ClientContext.ClientContext

local NAME = "CaptureButton"
local TEXT = Copy.Hud.Capture
local BUTTON_THEME = "green"
local STYLE: Theme.ButtonStyle = "Stud"
local SIZES = Theme.Sizes
local PLACE = SIZES.CaptureButton
local BUTTON_SIZE = SIZES.Buttons[STYLE].Size
local BAR_SIZE = SIZES.Bar.Size
local COMPACT = Theme.Compact

-- Roblox's jump button as the HUD layer sees it: its top and the layer's bottom in real px, and
-- the scale of the layer.
export type JumpButton = { read top: number, read layerBottom: number, read scale: number }

local CaptureButton = {}

-- The height of the button with its bar over it, in layer px: what stacks above it starts there.
CaptureButton.height = BUTTON_SIZE.Y + PLACE.Gap + BAR_SIZE.Y

-- How far above the bottom of the HUD layer the button sits, in layer px, for a player whose
-- preferred input is `preferred`, with Roblox's jump button where `jump` says, if it is drawn.
function CaptureButton.clearance(preferred: Enum.PreferredInput, jump: JumpButton?): number
	if preferred ~= Enum.PreferredInput.Touch then
		return PLACE.Margin
	end
	if jump == nil then
		return PLACE.TouchClearance
	end
	local above = (jump.layerBottom - jump.top) / jump.scale + PLACE.Gap
	return math.max(above, PLACE.Margin)
end

-- Measures Roblox's jump button against `layer`, the root of the HUD, or nil when it is not drawn.
local function jumpOf(guiRoot: Instance?, layer: Instance): JumpButton?
	local found = HudPieces.jumpButton(guiRoot)
	local scale = layer:FindFirstChildWhichIsA("UIScale")
	if found == nil or not layer:IsA("GuiObject") then
		return nil
	end
	return {
		top = found.AbsolutePosition.Y,
		layerBottom = layer.AbsolutePosition.Y + layer.AbsoluteSize.Y,
		scale = if scale then scale.Scale else 1,
	}
end

-- How far above the bottom of `layer`, the root of the HUD, the buttons of the bottom-right
-- corner start for the local player, clear of Roblox's jump button. Sprint and Calm stack on it.
function CaptureButton.bottomOf(ctx: ClientContext, layer: Instance): number
	local deps = ctx.deps
	local preferred = if deps.preferredInput
		then deps.preferredInput()
		else UserInputService.PreferredInput
	local clearance = CaptureButton.clearance(preferred, jumpOf(deps.guiRoot, layer))
	return if HudLayout.isCompact(layer)
		then math.max(clearance, COMPACT.CaptureBottom)
		else clearance
end

-- The frame that holds the button and its bar, for the bottom-right corner of the HUD.
local function buildRoot(): Frame
	local root = Layers.frame(NAME, nil)
	root.AnchorPoint = Vector2.new(1, 1)
	local width = math.max(BUTTON_SIZE.X, BAR_SIZE.X)
	root.Size = UDim2.fromOffset(width, CaptureButton.height)
	root.Visible = false
	return root
end

-- The button and the bar of the hold inside `root`, owned by `trove`.
local function buildPieces(root: Frame, trove: Packages.Trove): (Button.Handle, ProgressBar.Handle)
	local button = Button.new(root, {
		text = TEXT,
		theme = BUTTON_THEME,
		style = STYLE,
		-- Input's Capture action takes the press and the release; a tap alone does nothing.
		silent = true,
		onActivated = function() end,
	})
	Layers.own(trove, button)
	button.instance.AnchorPoint = Vector2.new(0.5, 1)
	button.instance.Position = UDim2.fromScale(0.5, 1)
	local bar = ProgressBar.new(root, { tone = "calm" })
	Layers.own(trove, bar)
	bar.instance.AnchorPoint = Vector2.new(0.5, 0)
	bar.instance.Position = UDim2.fromScale(0.5, 0)
	return button, bar
end

-- Tells the player why the server refused a capture, and `onShort` of a press that was too short.
local function explainRefusals(ctx: ClientContext, trove: Packages.Trove, onShort: () -> ())
	trove:Connect(ctx.Carry.CaptureRefused, function(code: string, beastId: string)
		-- CaptureLock names the biome, also to who let go before the server said it.
		local isLocked = code == "locked"
			or (code == "too_soon" and CaptureLock.isClosed(ctx, beastId))
		local text = if isLocked
			then CaptureLock.refusal(ctx, beastId)
			else Refusal.text("Capture", code)
		local isShort = not isLocked and CaptureRules.isShort(code)
		Toast.show(text, if isShort then "tip" else "bad")
		if isShort then
			onShort()
		end
	end)
end

-- Puts `root`, with `button` and `bar`, in its corner of `layer`, the root of the HUD.
local function placeIn(
	layer: Instance,
	ctx: ClientContext,
	root: Frame,
	button: GuiObject,
	bar: GuiObject
)
	-- A thinner bar on a phone, clear of the time of the Energy Drink.
	local compact = HudLayout.isCompact(layer)
	local thick = if compact then COMPACT.Bar else BAR_SIZE.Y
	local tall = if compact then COMPACT.CaptureTall else BUTTON_SIZE.Y
	button.Size = UDim2.fromOffset(BUTTON_SIZE.X, tall)
	bar.Size = UDim2.fromOffset(BAR_SIZE.X, thick)
	root.Size = UDim2.fromOffset(root.Size.X.Offset, tall + PLACE.Gap + thick)
	root.Position = UDim2.new(1, -PLACE.Margin, 1, -CaptureButton.bottomOf(ctx, layer))
end

-- Builds the button under `parent`, the root of the HUD, and returns its handle.
function CaptureButton.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(buildRoot())
	local button, bar = buildPieces(root, trove)
	local showLock = CaptureLock.new(button, { text = TEXT, theme = BUTTON_THEME }, ctx, trove)
	local ring = CaptureRing.new(button.instance, trove)
	local function fill(value: number)
		bar.setValue(value)
		bar.instance.Visible = value > 0
	end
	local gesture = CaptureGesture.new({ button = button.instance, fill = fill }, ctx, trove)
	local function showProgress(value: number)
		ring(value)
		gesture.progress(value)
		fill(value)
	end
	local function place()
		placeIn(parent, ctx, root, button.instance, bar.instance)
	end
	ctx.Input.bindButton("Capture", button.instance)
	Layers.own(trove, KeyHint.new(button.instance, ctx, "Capture"))
	trove:Connect(ctx.Carry.CaptureProgress, showProgress)
	explainRefusals(ctx, trove, gesture.tap)
	trove:Connect(ctx.BiomeControls.Changed, showLock)
	trove:Connect(ctx.Carry.CapturableChanged, function(can: boolean)
		root.Visible = can
		if can then
			-- The touch controls may have come or moved since the button last showed.
			place()
			showLock()
		else
			-- A finger may be on the button: hidden, it might never tell the action it let go.
			ctx.Input.release("Capture")
		end
	end)
	trove:Connect(UserInputService:GetPropertyChangedSignal("PreferredInput"), place)
	showProgress(0)
	showLock()
	HudLayout.follow(parent, trove, place)
	root.Visible = ctx.Carry.canCapture()
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return CaptureButton
