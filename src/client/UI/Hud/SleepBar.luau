--!strict
-- SleepBar: the Sleep bar of each carried beast, at the top center of the HUD. The client works
-- each one out with SleepRules from what the server last sent and the clock the two share
-- (decision D53), a few times per second; its tone says the beast's mood, and an awake one says so.
-- A restless one trembles, and one that is awake in the cart at home, which only a Calm can deliver
-- (decision D77), says that. One or two beasts take a row each; the three or more of a cart go in two columns. Hidden with no
-- cargo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local OwnPlot = require(script.Parent.Parent.OwnPlot)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local ProgressBar = require(script.Parent.Parent.Primitives.ProgressBar)
local Theme = require(script.Parent.Parent.Theme)
local HudLayout = require(script.Parent.HudLayout)

type ClientContext = ClientContext.ClientContext

local NAME = "SleepBar"
local ICON = "Sleep"
local PLACE = Theme.Sizes.SleepBar
local BAR_SIZE = Theme.Sizes.Bar.Size
local WIDTH = HudLayout.stackWidth
local TEXTS = Copy.Hud.Sleep
local TREMBLE = Theme.Guide.Tremble
-- A bar shows its value as a percent of SleepMax, rounded up: it reads 0 only once it is empty.
local PERCENT = 100
-- The tone of a bar by the mood its beast shows.
local TONES: { [TripTypes.Mood]: ProgressBar.Tone } =
	{ Asleep = "calm", Restless = "warn", Awake = "danger" }
table.freeze(TONES)

-- One row on screen: a bar and the tone it shows now. Rows are made as the cargo grows and kept.
type Row = { frame: Frame, icon: Frame, bar: ProgressBar.Handle, tone: ProgressBar.Tone }

local SleepBar = {}

-- The frame the rows go in, at the top center of the HUD.
local function buildRoot(): Frame
	local root = Layers.frame(NAME, nil)
	root.AnchorPoint = Vector2.new(0.5, 0)
	root.Position = UDim2.new(0.5, 0, 0, PLACE.Top)
	root.Size = UDim2.fromOffset(WIDTH, 0)
	root.Visible = false
	return root
end

-- A row under `root`: the icon as a tilted sticker at the left and the bar after it.
local function buildRow(root: Frame, trove: Packages.Trove): Row
	local frame: Frame = trove:Add(Layers.frame("Row", nil))
	local icon = Icon.new(frame, { name = ICON, size = PLACE.Icon })
	icon.instance.AnchorPoint = Vector2.new(0, 0.5)
	icon.instance.Position = UDim2.fromScale(0, 0.5)
	icon.instance.Rotation = PLACE.Tilt
	icon.instance.ZIndex = Layers.Z.Sticker
	local bar = ProgressBar.new(frame, { tone = "calm" })
	Layers.own(trove, bar)
	bar.instance.AnchorPoint = Vector2.new(1, 0.5)
	bar.instance.Position = UDim2.fromScale(1, 0.5)
	frame.Parent = root
	return { frame = frame, icon = icon.instance, bar = bar, tone = "calm" }
end

-- Puts every row in its place for `count` beasts: one column, or two of smaller rows, tighter on a
-- phone's layer, where five or more go in three.
local function arrange(root: Frame, rows: { Row }, count: number, compact: boolean)
	local columns = HudLayout.sleepColumns(count, compact)
	local side, gap = HudLayout.sleepRow(count, compact)
	local height = math.max(BAR_SIZE.Y, side)
	local whole = HudLayout.sleepWidth(count, compact)
	local width = (whole - (columns - 1) * PLACE.Gap) / columns
	-- Three in a row have no room for the picture: the bar says what it is.
	local hasIcon = columns < 3
	local beside = if hasIcon then side + PLACE.Gap else 0
	for index, row in rows do
		local column, line = (index - 1) % columns, (index - 1) // columns
		row.frame.Position = UDim2.fromOffset(column * (width + PLACE.Gap), line * (height + gap))
		row.frame.Size = UDim2.fromOffset(width, height)
		row.icon.Size = UDim2.fromOffset(side, side)
		row.icon.Visible = hasIcon
		row.bar.instance.Size = UDim2.fromOffset(width - beside, BAR_SIZE.Y)
	end
	root.Size = UDim2.fromOffset(whole, HudLayout.underSleep(count, compact) - PLACE.Top)
end

-- Shows `beast`'s bar at `now` in `row`: how full, its percent, or that it is awake, and the tone of
-- its mood; `awake` is what it says of one that is.
local function paint(row: Row, beast: TripTypes.TripBeast, now: number, awake: string)
	local meter = SleepRules.meterAt(beast, now)
	local mood = SleepRules.stateOf(meter)
	-- An empty bar would show nothing of its tone: an awake beast fills it with danger.
	row.bar.setValue(if mood == "Awake" then 1 else meter / TripConfig.SleepMax)
	row.bar.setText(
		if mood == "Awake"
			then awake
			else string.format(TEXTS.Asleep, math.ceil(meter * PERCENT / TripConfig.SleepMax))
	)
	local tone = TONES[mood]
	if tone ~= row.tone then
		row.tone = tone
		row.bar.setTone(tone)
		row.bar.instance.Rotation = 0
	end
end

-- Shakes the bars of the restless beasts, each out of step with the one before, `phase` radians on.
local function tremble(rows: { Row }, phase: number)
	for index, row in rows do
		if row.tone == "warn" and row.frame.Visible then
			row.bar.instance.Rotation = TREMBLE.Turn * math.sin(phase + index)
		end
	end
end

-- What the bar of an awake beast says: at home, with the cart out, that it needs a Calm.
local function awakeText(ctx: ClientContext): string
	local cart = ctx.CartControls.view()
	local waits = cart ~= nil and cart.mode == "out" and OwnPlot.isHome(ctx)
	return if waits then TEXTS.AtHome else TEXTS.Awake
end

-- Calls `update` a few times per second and shakes the bars of `rows` that are restless on each frame.
local function follow(ctx: ClientContext, rows: { Row }, trove: Packages.Trove, update: () -> ())
	local frame = ctx.deps.frame
	if frame == nil then
		return
	end
	local sinceCheck, phase = 0, 0
	trove:Connect(frame, function(seconds: number)
		debug.profilebegin(NAME)
		sinceCheck += seconds
		if sinceCheck >= BeastLook.ViewCheckSeconds then
			sinceCheck = 0
			update()
		end
		phase = (phase + TREMBLE.Speed * seconds) % (2 * math.pi)
		tremble(rows, phase)
		debug.profileend()
	end)
end

-- Builds the bars under `parent`, the root of the HUD, and returns the screen's handle.
function SleepBar.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(buildRoot())
	local rows: { Row } = {}
	local arranged, folded = 0, false
	local function update()
		local cargo = ctx.TripControls.cargo()
		local serverTime = ctx.deps.serverTime
		local now = if serverTime then serverTime() else 0
		while #rows < #cargo do
			table.insert(rows, buildRow(root, trove))
		end
		local compact = HudLayout.isCompact(parent)
		if #cargo ~= arranged or compact ~= folded then
			arranged, folded = #cargo, compact
			arrange(root, rows, arranged, folded)
		end
		local awake = awakeText(ctx)
		for index, row in rows do
			local beast = cargo[index]
			row.frame.Visible = beast ~= nil
			if beast then
				paint(row, beast, now, awake)
			end
		end
		root.Visible = #cargo > 0
	end
	trove:Connect(ctx.TripControls.CargoChanged, update)
	follow(ctx, rows, trove, update)
	update()
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return SleepBar
