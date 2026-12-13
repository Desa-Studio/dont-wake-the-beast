--!strict
-- CaptureButton: the HUD button that captures the beast in reach, with a bar over it that fills
-- over the hold. It shows only while Carry has something to capture. The button belongs to the
-- Capture action of Input, so a touch goes the same way as E and ButtonX.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Button = require(script.Parent.Parent.Primitives.Button)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local ProgressBar = require(script.Parent.Parent.Primitives.ProgressBar)
local Theme = require(script.Parent.Parent.Theme)

type ClientContext = Context.ClientContext

local NAME = "CaptureButton"
local TEXT = "Capture"
local BUTTON_THEME = "green"
local STYLE: Theme.ButtonStyle = "Stud"
local SIZES = Theme.Sizes
local PLACE = SIZES.CaptureButton
local BUTTON_SIZE = SIZES.Buttons[STYLE].Size
local BAR_SIZE = SIZES.Bar.Size

local CaptureButton = {}

-- The frame that holds the button and its bar, for the bottom-right corner of the HUD.
local function buildRoot(): Frame
	local root = Layers.frame(NAME, nil)
	root.AnchorPoint = Vector2.new(1, 1)
	root.Position = UDim2.new(1, -PLACE.Margin, 1, -PLACE.Margin)
	local width = math.max(BUTTON_SIZE.X, BAR_SIZE.X)
	root.Size = UDim2.fromOffset(width, BUTTON_SIZE.Y + PLACE.Gap + BAR_SIZE.Y)
	root.Visible = false
	return root
end

-- Builds the button under `parent`, the root of the HUD, and returns its handle.
function CaptureButton.build(parent: Instance, ctx: ClientContext): Context.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(buildRoot())
	local button = Button.new(root, {
		text = TEXT,
		theme = BUTTON_THEME,
		style = STYLE,
		-- Input's Capture action takes the press and the release; a tap alone does nothing.
		onActivated = function() end,
	})
	Layers.own(trove, button)
	button.instance.AnchorPoint = Vector2.new(0.5, 1)
	button.instance.Position = UDim2.fromScale(0.5, 1)
	local bar = ProgressBar.new(root, { tone = "calm" })
	Layers.own(trove, bar)
	bar.instance.AnchorPoint = Vector2.new(0.5, 0)
	bar.instance.Position = UDim2.fromScale(0.5, 0)

	local function showProgress(value: number)
		bar.setValue(value)
		bar.instance.Visible = value > 0
	end
	showProgress(0)
	ctx.Input.bindButton("Capture", button.instance)
	trove:Connect(ctx.Carry.CaptureProgress, showProgress)
	trove:Connect(ctx.Carry.CapturableChanged, function(can: boolean)
		root.Visible = can
	end)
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
