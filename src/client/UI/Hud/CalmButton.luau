--!strict
-- CalmButton: the HUD button that calms the carried beasts or, with empty arms, helps the nearest
-- carrier (decision D58), with the charges left or, once a minute, for none (spec 010, Q). A bar over it
-- fills over the Calm in progress.
-- It belongs to the Calm action of Input, so a touch goes the same way as the key and the
-- gamepad. It turns red and pulses while the beast of the own cargo that it calms is awake: that beast is
-- awake, and Calm is what puts it back to sleep; not during a Calm, when there is nothing to press for. In the
-- escape window it is off: the server takes no Calm then, and a press would spend the seconds the
-- player has to save the beast. It sits over the Sprint button, clear of Roblox's jump button on
-- touch; on a phone it folds to a tile up and left of Sprint, beside Capture. It shows while there is a
-- beast to calm, of the player or of who they may help. By a giant that wakes up it calms the giant, for
-- no charge (spec 007, G1), and its bar fills up to the seconds that are paid.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local GiantConfig = require(ReplicatedStorage.Shared.Config.Giant)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local WakeRules = require(ReplicatedStorage.Shared.Rules.WakeRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Button = require(script.Parent.Parent.Primitives.Button)
local KeyHint = require(script.Parent.Parent.Primitives.KeyHint)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local ProgressBar = require(script.Parent.Parent.Primitives.ProgressBar)
local Toast = require(script.Parent.Parent.Primitives.Toast)
local Refusal = require(script.Parent.Parent.Refusal)
local Theme = require(script.Parent.Parent.Theme)
local CaptureButton = require(script.Parent.CaptureButton)
local HudLayout = require(script.Parent.HudLayout)

type ClientContext = ClientContext.ClientContext

local NAME = "CalmButton"
local TEXTS = Copy.Hud
local ICON = "Calm"
local CALM_THEME = "green"
local HELP_THEME = "blue"
local AWAKE_THEME = "red"
local STYLE: Theme.ButtonStyle = "Stud"
local SIZES = Theme.Sizes
local BUTTON_SIZE = SIZES.Buttons[STYLE].Size
local BAR_SIZE = SIZES.Bar.Size
local GAP = SIZES.TripButtons.Gap
local COMPACT = Theme.Compact
local TILE = COMPACT.Calm.Size
-- How far above the bottom of the corner it sits: over Capture and Sprint.
local RISE = CaptureButton.height + GAP + BUTTON_SIZE.Y + GAP

-- What the screen changes after it is built.
type View = {
	root: Frame,
	scale: UIScale,
	button: Button.Handle,
	bar: ProgressBar.Handle,
	isTile: boolean,
	stopPulse: (() -> ())?,
}

local CalmButton = {}

-- The frame that holds the button and the bar of the Calm, in the bottom-right corner.
local function buildRoot(): Frame
	local root = Layers.frame(NAME, nil)
	root.AnchorPoint = Vector2.new(1, 1)
	return root
end

-- The button and the bar of the Calm inside `root`, owned by `trove`.
local function buildPieces(root: Frame, trove: Packages.Trove): View
	local button = Button.new(root, {
		text = "",
		theme = CALM_THEME,
		style = STYLE,
		icon = ICON,
		-- Input's Calm action takes the press; a tap alone does nothing more.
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
	bar.instance.Visible = false
	local scale = Instance.new("UIScale")
	scale.Parent = button.instance
	return { root = root, scale = scale, button = button, bar = bar, isTile = false }
end

-- Puts the button and its bar in their place on `layer`: the column over Capture and Sprint, or a
-- tile beside Capture on a phone.
local function arrange(view: View, ctx: ClientContext, layer: Instance)
	local compact = HudLayout.isCompact(layer)
	local width = if compact then TILE.X else math.max(BUTTON_SIZE.X, BAR_SIZE.X)
	local height = if compact then COMPACT.Bar else BAR_SIZE.Y
	local size = if compact then TILE else BUTTON_SIZE
	view.isTile = compact
	view.button.setTile(compact)
	view.button.instance.Size = UDim2.fromOffset(size.X, size.Y)
	view.bar.instance.Size = UDim2.fromOffset(if compact then TILE.X else BAR_SIZE.X, height)
	local gap = if compact then COMPACT.Gap else SIZES.CaptureButton.Gap
	view.root.Size = UDim2.fromOffset(width, size.Y + gap + height)
	if compact then
		view.root.Position = UDim2.new(1, -COMPACT.Calm.Right, 1, -COMPACT.Calm.Bottom)
	else
		local bottom = CaptureButton.bottomOf(ctx, layer) + RISE
		view.root.Position = UDim2.new(1, -SIZES.CaptureButton.Margin, 1, -bottom)
	end
end

-- Whether the beast of the own cargo that a Calm raises is awake at `now`.
local function isAwake(cargo: { TripTypes.TripBeast }, now: number): boolean
	-- Reason: a TripBeast is a bar with a name; a list of one is not a list of the other.
	local next = WakeRules.calmed(cargo :: any, now)
	return next ~= nil and SleepRules.stateOf(SleepRules.meterAt(cargo[next], now)) == "Awake"
end

-- Shows on the button that it calms the giant, if it does; returns whether.
local function offerGiant(view: View, ctx: ClientContext): boolean
	local giant = ctx.GiantControls
	if not giant.takesPress() then
		return false
	end
	local isCalming = giant.calming()
	view.button.setText(if isCalming then Copy.Giant.Holding else Copy.Giant.Button)
	view.button.setTheme(CALM_THEME)
	view.button.setDisabled(false)
	view.root.Visible = true
	-- It asks for a press, and keeps still under who holds on.
	Pulse.toggle(view, view.scale, not isCalming)
	return true
end

-- What the button says to who may help somebody: the free help of the minute first, then the charges, and
-- how long until the next one for who has none. The tile of a phone (`isShort`) has room for one word.
local function helpText(trip: ClientContext.TripControlsController, isShort: boolean): string
	local charges, wait = trip.calmCharges(), trip.freeHelpIn()
	if wait <= 0 then
		return if isShort then TEXTS.HelpFreeShort else TEXTS.HelpFree
	elseif charges > 0 then
		return string.format(TEXTS.Help, charges)
	end
	return if isShort then Format.clock(wait) else string.format(TEXTS.HelpIn, math.ceil(wait))
end

-- Why a Calm does not start, for the refusal `code`: who only has to wait to help reads for how long.
local function refusalText(trip: ClientContext.TripControlsController, code: string): string
	return if code == "help_wait" then helpText(trip, false) else Refusal.text("Calm", code)
end

-- Writes what the button offers after the trip state: Calm for the own cargo, Help for the
-- nearest carrier with empty arms, and off with no charges or nothing to calm. A Calm in progress
-- keeps it on, as it is what goes on, but without inviting; for a moment after it, a press asks for nothing and
-- it is off. An awake beast turns it red.
-- With the escape window open it offers nothing.
local function refresh(view: View, ctx: ClientContext)
	if offerGiant(view, ctx) then
		return
	end
	local trip, button = ctx.TripControls, view.button
	local serverTime = ctx.deps.serverTime
	local charges, cargo = trip.calmCharges(), trip.cargo()
	local carrying = #cargo > 0
	local calm = trip.calm()
	local calming = calm ~= nil
	local escaping = ctx.ShopControls.escape() ~= nil
	local awake = not (calming or escaping)
		and isAwake(cargo, if serverTime then serverTime() else 0)
	-- A help goes on farther than where it begins, and it is still one there.
	local target = if calm then calm.targetUserId else trip.helpTarget()
	local helping = not carrying and target ~= nil
	button.setText(
		if helping then helpText(trip, view.isTile) else string.format(TEXTS.Calm, charges)
	)
	button.setTheme(if helping then HELP_THEME elseif awake then AWAKE_THEME else CALM_THEME)
	local shows = carrying or helping or calming
	if view.root.Visible and not shows and ctx.Input.device() == "Touch" then
		-- A finger may be on the button: hidden, it might never tell the action it let go.
		ctx.Input.release("Calm")
	end
	view.root.Visible = shows
	local isAble = if helping then trip.canHelp() else carrying and charges > 0
	local idle = escaping or not isAble or trip.isTooSoon()
	button.setDisabled(not calming and idle)
	Pulse.toggle(view, view.scale, awake and not idle)
end

-- Fills the bar over the Calm in progress, measured on the clock shared with the server.
local function showCalm(bar: ProgressBar.Handle, ctx: ClientContext)
	local calm = ctx.TripControls.calm()
	local serverTime = ctx.deps.serverTime
	local isOnGiant = calm == nil and ctx.GiantControls.calming()
	bar.instance.Visible = calm ~= nil or isOnGiant
	if isOnGiant then
		bar.setValue(ctx.GiantControls.helped() / GiantConfig.HelpSeconds)
	end
	if calm and serverTime then
		local started = calm.endsAt - TripConfig.CalmSeconds
		bar.setValue((serverTime() - started) / TripConfig.CalmSeconds)
	end
end

-- Follows the frames: the bar of a Calm in progress on each one, and a few times per second whether
-- a beast woke up, which changes without an event.
local function follow(view: View, ctx: ClientContext, trove: Packages.Trove)
	local frame = ctx.deps.frame
	if frame == nil then
		return
	end
	local sinceCheck, wasTooSoon = 0, false
	trove:Connect(frame, function(seconds: number)
		debug.profilebegin(NAME)
		sinceCheck += seconds
		if ctx.TripControls.calm() or ctx.GiantControls.calming() then
			showCalm(view.bar, ctx)
		end
		-- It is back in the very frame in which a press does something: Danger may ask for one then.
		local isTooSoon = ctx.TripControls.isTooSoon()
		if sinceCheck >= BeastLook.ViewCheckSeconds or isTooSoon ~= wasTooSoon then
			sinceCheck, wasTooSoon = 0, isTooSoon
			refresh(view, ctx)
		end
		debug.profileend()
	end)
end

-- Builds the button under `parent`, the root of the HUD, and returns its handle.
function CalmButton.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(buildRoot())
	local view = buildPieces(root, trove)
	trove:Add(function()
		Pulse.toggle(view, view.scale, false)
	end)
	local trip = ctx.TripControls
	local function update()
		refresh(view, ctx)
		showCalm(view.bar, ctx)
	end
	local function place()
		arrange(view, ctx, parent)
	end
	ctx.Input.bindButton("Calm", view.button.instance)
	Layers.own(trove, KeyHint.new(view.button.instance, ctx, "Calm"))
	trove:Connect(trip.CalmChargesChanged, update)
	trove:Connect(trip.HelpTargetChanged, update)
	trove:Connect(trip.CalmChanged, update)
	trove:Connect(ctx.ShopControls.EscapeChanged, update)
	trove:Connect(ctx.GiantControls.Changed, update)
	trove:Connect(ctx.GiantControls.Refused, function(code: string)
		Toast.show(Refusal.text("Giant", code), "bad")
	end)
	trove:Connect(trip.CalmRefused, function(code: string)
		Toast.show(refusalText(trip, code), "bad")
	end)

	trove:Connect(trip.CargoChanged, function()
		update()
		place()
	end)
	follow(view, ctx, trove)
	-- The touch controls may have come or moved since the last look; Capture looks again here too.
	trove:Connect(ctx.Carry.CapturableChanged, place)
	trove:Connect(UserInputService:GetPropertyChangedSignal("PreferredInput"), place)
	update()
	HudLayout.follow(parent, trove, place)
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return CalmButton
