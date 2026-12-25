--!strict
-- SprintButton: the HUD button that holds Sprint, blue at rest and orange while the player
-- sprints. It belongs to the Sprint action of Input, so a touch goes the same way as LeftShift
-- and the gamepad. It sits over the Capture button, clear of Roblox's jump button on touch; on a
-- phone, whose HUD has no room for that column, it folds to a tile at the left of the jump button. It
-- shows on a trip only, and not on the first one of a player: running wakes up who they go for, and nothing has
-- told them yet (spec 009, D); but for who carries a beast without a Calm left, who is told to run home. Its key
-- works anywhere.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local OwnPlot = require(script.Parent.Parent.OwnPlot)
local Button = require(script.Parent.Parent.Primitives.Button)
local KeyHint = require(script.Parent.Parent.Primitives.KeyHint)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local CaptureButton = require(script.Parent.CaptureButton)
local HudLayout = require(script.Parent.HudLayout)
local Moment = require(script.Parent.Moment)
local Speech = require(script.Parent.Speech)

type ClientContext = ClientContext.ClientContext

local NAME = "SprintButton"
local TEXT = Copy.Hud.Sprint
local ICON = "Sprint"
local REST_THEME = "blue"
local SPRINT_THEME = "orange"
local STYLE: Theme.ButtonStyle = "Stud"
local SIZES = Theme.Sizes
local COMPACT = Theme.Compact.Sprint
local BUTTON_SIZE = SIZES.Buttons[STYLE].Size
-- How far above the bottom of the corner it sits: right over the Capture button and its bar.
local RISE = CaptureButton.height + SIZES.TripButtons.Gap

local SprintButton = {}

-- Puts the key of `hint` on the corner of the button or, on a tile, which Shift is as wide as, over its
-- top edge: the picture stays in sight.
local function placeKey(hint: KeyHint.Handle, corner: UDim2, tile: boolean)
	hint.instance.AnchorPoint = if tile then Vector2.new(0.5, 1) else Vector2.zero
	hint.instance.Position = if tile then UDim2.new(0.5, 0, 0, COMPACT.KeyDip) else corner
end

-- Where the button goes in the layer `parent`: its own spot on a phone, or right over the Capture button.
local function placeOf(ctx: ClientContext, parent: Instance, compact: boolean): UDim2
	if compact then
		return UDim2.new(1, -COMPACT.Right, 1, -COMPACT.Bottom)
	end
	local bottom = CaptureButton.bottomOf(ctx, parent) + RISE
	return UDim2.new(1, -SIZES.CaptureButton.Margin, 1, -bottom)
end

-- Whether nobody has told the player yet what running is for.
local function isTooSoon(ctx: ClientContext): boolean
	local trip = ctx.TripControls
	return Speech.isFirstTrip(ctx) and not (#trip.cargo() > 0 and trip.calmCharges() < 1)
end

-- Shows `root` while the trip lasts, from the second one on.
local function followMoment(root: Frame, ctx: ClientContext, trove: Packages.Trove)
	local function look()
		-- Until the server says which plot is theirs and their character comes, nobody is on a trip.
		local isPlaced = OwnPlot.layout(ctx) ~= nil and OwnPlot.standing(ctx) ~= nil
		local shows = isPlaced and Moment.of(ctx) == "trip" and not isTooSoon(ctx)
		if root.Visible and not shows and ctx.Input.device() == "Touch" then
			-- A finger may be on the button: hidden, it might never tell the action it let go.
			ctx.Input.release("Sprint")
		end
		root.Visible = shows
	end
	Moment.follow(ctx, trove, look)
	trove:Connect(ctx.TutorialView.Changed, look)
	trove:Connect(ctx.TripControls.CalmChargesChanged, look)
	look()
end

-- Builds the button under `parent`, the root of the HUD, and returns its handle.
function SprintButton.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	root.AnchorPoint = Vector2.new(1, 1)
	local button = Button.new(root, {
		text = TEXT,
		theme = REST_THEME,
		style = STYLE,
		icon = ICON,
		-- Input's Sprint action takes the press and the release; a tap alone does nothing.
		silent = true,
		onActivated = function() end,
	})
	Layers.own(trove, button)
	local hint = KeyHint.new(button.instance, ctx, "Sprint")
	Layers.own(trove, hint)
	local corner = hint.instance.Position
	local function paint(on: boolean)
		button.setTheme(if on then SPRINT_THEME else REST_THEME)
	end
	local function place()
		local compact = HudLayout.isCompact(parent)
		local size = if compact then COMPACT.Size else BUTTON_SIZE
		button.setTile(compact)
		button.instance.Size = UDim2.fromOffset(size.X, size.Y)
		root.Size = UDim2.fromOffset(size.X, size.Y)
		placeKey(hint, corner, compact)
		root.Position = placeOf(ctx, parent, compact)
	end
	ctx.Input.bindButton("Sprint", button.instance)
	trove:Connect(ctx.TripControls.SprintChanged, paint)
	-- The touch controls may have come or moved since the last look.
	trove:Connect(ctx.TripControls.CargoChanged, place)
	trove:Connect(ctx.Carry.CapturableChanged, place)
	trove:Connect(UserInputService:GetPropertyChangedSignal("PreferredInput"), place)
	followMoment(root, ctx, trove)
	paint(ctx.TripControls.sprinting())
	HudLayout.follow(parent, trove, place)
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return SprintButton
