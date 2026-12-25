--!strict
-- SleepBar: the Sleep bar of each carried beast, at the top center of the HUD. The client works
-- each one out with SleepRules from what the server last sent and the clock the two share
-- (decision D53), a few times per second; its tone says the beast's mood, and an awake one says so.
-- A restless one trembles, a bump jolts them all, and one that is awake in the cart at home, which only a Calm can deliver
-- (decision D77), says that. One or two beasts take a row each; the three or more of a cart go in two
-- columns or, on a phone, in one row: those in danger, and one bar for the rest. Hidden with no cargo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local HazardRules = require(ReplicatedStorage.Shared.Rules.HazardRules)
local SleepFoldRules = require(ReplicatedStorage.Shared.Rules.SleepFoldRules)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local Tremble = require(script.Parent.Parent.Motion.Tremble)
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
local JOLT = Theme.Guide.Jolt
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

-- Puts `rows` in their place, `columns` in each line, which is `whole` px wide, with an icon of `side` px
-- and `gap` px under each line.
local function arrange(
	rows: { Row },
	columns: number,
	size: { read whole: number, read side: number, read gap: number }
)
	local side, height = size.side, math.max(BAR_SIZE.Y, size.side)
	local width = (size.whole - (columns - 1) * PLACE.Gap) / columns
	-- Three in a row have no room for the picture: the bar says what it is.
	local hasIcon = columns < 3
	local beside = if hasIcon then side + PLACE.Gap else 0
	for index, row in rows do
		local column, line = (index - 1) % columns, (index - 1) // columns
		row.frame.Position =
			UDim2.fromOffset(column * (width + PLACE.Gap), line * (height + size.gap))
		row.frame.Size = UDim2.fromOffset(width, height)
		row.icon.Size = UDim2.fromOffset(side, side)
		row.icon.Visible = hasIcon
		row.bar.instance.Size = UDim2.fromOffset(width - beside, BAR_SIZE.Y)
	end
end

-- A function that puts `rows` of `root` in their place for `shown` bars of `count` beasts, when that
-- changes or there are more of them.
local function placer(
	root: Frame,
	rows: { Row }
): (shown: number, count: number, compact: boolean) -> ()
	local arranged = ""
	return function(shown: number, count: number, compact: boolean)
		local key = `{shown} {count} {compact} {#rows}`
		if key == arranged then
			return
		end
		arranged = key
		local side, gap = HudLayout.sleepRow(count, compact)
		local whole = HudLayout.sleepWidth(count, compact)
		local columns = if HudLayout.sleepFolds(count, compact)
			then math.max(shown, 1)
			else HudLayout.sleepColumns(count, compact)
		arrange(rows, columns, { whole = whole, side = side, gap = gap })
		root.Size = UDim2.fromOffset(whole, HudLayout.underSleep(count, compact) - PLACE.Top)
	end
end

-- Shows `meter` in `row`, saying `text`, in the tone of its mood. An empty bar would show nothing of its
-- tone: that of an awake beast is full of danger.
local function paint(row: Row, meter: number, text: string)
	local mood = SleepRules.stateOf(meter)
	row.bar.setValue(if mood == "Awake" then 1 else meter / TripConfig.SleepMax)
	row.bar.setText(text)
	local tone = TONES[mood]
	if tone ~= row.tone then
		row.tone = tone
		row.bar.setTone(tone)
		row.bar.instance.Rotation = 0
	end
end

local function percentOf(meter: number): number
	return math.ceil(meter * PERCENT / TripConfig.SleepMax)
end

-- What the bar of one beast says; `awake` is for one that is.
local function textOf(meter: number, awake: string): string
	return if SleepRules.stateOf(meter) == "Awake"
		then awake
		else string.format(TEXTS.Asleep, percentOf(meter))
end

-- One bar to draw: its meter and what it says.
type Face = { read meter: number, read text: string }

-- The bars that show for `meters`: one each or, when they fold, those in danger and one for the rest.
local function facesOf(meters: { number }, folds: boolean, awake: string): { Face }
	local faces: { Face } = {}
	if not folds then
		for _, meter in meters do
			table.insert(faces, { meter = meter, text = textOf(meter, awake) })
		end
		return faces
	end
	local fold = SleepFoldRules.fold(meters, Theme.Compact.FoldWhole)
	for _, index in fold.whole do
		local meter = meters[index]
		table.insert(faces, { meter = meter, text = textOf(meter, awake) })
	end
	if fold.rest > 0 then
		local isAsleep = SleepRules.stateOf(fold.restMeter) == "Asleep"
		local text = string.format(
			if isAsleep then TEXTS.Rest else TEXTS.More,
			fold.rest,
			percentOf(fold.restMeter)
		)
		table.insert(faces, { meter = fold.restMeter, text = text })
	end
	return faces
end

-- Shakes the bars of the restless beasts, `phase` radians on, and those of all that sleep up to `jolt` degrees.
local function tremble(rows: { Row }, phase: number, jolt: number)
	for index, row in rows do
		if row.tone == "danger" or not row.frame.Visible then
			continue
		end
		local turn = if row.tone == "warn" then Tremble.turn(phase, index) else 0
		row.bar.instance.Rotation = turn + Tremble.turn(phase, index, jolt)
	end
end

-- Follows the bumps of the player. Returns how far the last one still shakes the bars, `seconds` later.
local function jolts(ctx: ClientContext, trove: Packages.Trove): (seconds: number) -> number
	local most, left = 0, 0
	trove:Connect(ctx.NetClient.Noticed, function(notice: TripTypes.Notice)
		if notice.kind == "bump" then
			local took = HazardRules.loss(notice.hazard, ctx.TripControls.sprinting(), 0)
			most, left = math.min(JOLT.Turn * took, JOLT.Most), JOLT.Seconds
		end
	end)
	return function(seconds: number): number
		left = math.max(0, left - seconds)
		return most * left / JOLT.Seconds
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
	local jolt = jolts(ctx, trove)
	trove:Connect(frame, function(seconds: number)
		debug.profilebegin(NAME)
		sinceCheck += seconds
		if sinceCheck >= BeastLook.ViewCheckSeconds then
			sinceCheck = 0
			update()
		end
		phase = Tremble.pass(phase, seconds)
		tremble(rows, phase, jolt(seconds))
		debug.profileend()
	end)
end

-- Builds the bars under `parent`, the root of the HUD, and returns the screen's handle.
function SleepBar.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(buildRoot())
	local rows: { Row } = {}
	local place = placer(root, rows)
	local function update()
		local cargo = ctx.TripControls.cargo()
		local serverTime = ctx.deps.serverTime
		local now = if serverTime then serverTime() else 0
		local meters: { number } = {}
		for _, beast in cargo do
			table.insert(meters, SleepRules.meterAt(beast, now))
		end
		local compact = HudLayout.isCompact(parent)
		local faces = facesOf(meters, HudLayout.sleepFolds(#cargo, compact), awakeText(ctx))
		while #rows < #faces do
			table.insert(rows, buildRow(root, trove))
		end
		place(#faces, #cargo, compact)
		for index, row in rows do
			local face = faces[index]
			row.frame.Visible = face ~= nil
			if face then
				paint(row, face.meter, face.text)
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
