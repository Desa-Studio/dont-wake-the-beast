--!strict
-- SleepBar: the Sleep bar of each carried beast, at the top center of the HUD. The client works
-- each one out with SleepRules from what the server last sent and the clock the two share
-- (decision D53), a few times per second; its tone says the beast's mood, and an awake one says so.
-- With little time left, the one that wakes up first says in how many seconds (Rules/WakeRules).
-- A restless one trembles; a bump jolts them all, and each says for a moment what it took (SleepHits); and one that is awake in the cart at home, which only a Calm can deliver
-- (decision D77), says that. One or two beasts take a row each; the three or more of a cart go in two
-- columns or, on a phone, in one row: those in danger, and one bar for the rest. Hidden with no cargo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local SleepFoldRules = require(ReplicatedStorage.Shared.Rules.SleepFoldRules)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local WakeRules = require(ReplicatedStorage.Shared.Rules.WakeRules)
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
local SleepHits = require(script.Parent.SleepHits)
local Speech = require(script.Parent.Speech)

type ClientContext = ClientContext.ClientContext

local NAME = "SleepBar"
local ICON = "Sleep"
local PLACE = Theme.Sizes.SleepBar
local BAR_SIZE = Theme.Sizes.Bar.Size
local WIDTH = HudLayout.stackWidth
local TEXTS = Copy.Hud.Sleep
-- A bar shows its value as a percent of SleepMax, rounded up: it reads 0 only once it is empty.
local PERCENT = 100
-- The tone of a bar by the mood its beast shows.
local TONES: { [TripTypes.Mood]: ProgressBar.Tone } =
	{ Asleep = "calm", Restless = "warn", Awake = "danger" }
table.freeze(TONES)

-- One row on screen: a bar, the tone it shows now and the hit it says. Rows are made as the cargo grows and kept.
type Row = {
	frame: Frame,
	icon: Frame,
	bar: ProgressBar.Handle,
	tone: ProgressBar.Tone,
	hit: SleepHits.Hit?,
}

-- One bar to draw: its meter, what it says and the last hit it took, to say that instead for a moment.
type Face = { read meter: number, read text: string, read hit: SleepHits.Hit? }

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
	return { frame = frame, icon = icon.instance, bar = bar, tone = "calm", hit = nil }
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

-- Shows `face` in `row`, in the tone of its mood. An empty bar would show nothing of its tone: that of an awake
-- beast is full of danger.
local function paint(row: Row, face: Face)
	local mood = SleepRules.stateOf(face.meter)
	row.bar.setValue(if mood == "Awake" then 1 else face.meter / TripConfig.SleepMax)
	local hit = if mood == "Awake" then nil else face.hit
	row.bar.setText(if hit then string.format(TEXTS.Lost, hit.points) else face.text)
	if hit ~= row.hit then
		row.hit = hit
		row.bar.shout(hit ~= nil)
	end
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

-- The hardest of the hits on the beasts of `all` whose places are not in `besides`.
local function worstOf(all: { Face }, besides: { number }): SleepHits.Hit?
	local worst: SleepHits.Hit? = nil
	for index, face in all do
		local hit = if table.find(besides, index) then nil else face.hit
		if hit and (worst == nil or hit.points > worst.points) then
			worst = hit
		end
	end
	return worst
end

-- The bars that show for the beasts whose own are `all`: those or, when they fold, those in danger and one for
-- the rest. That of `first`, which says its seconds, shows whole.
local function facesOf(all: { Face }, folds: boolean, first: number?): { Face }
	if not folds then
		return all
	end
	local meters: { number } = {}
	for _, face in all do
		table.insert(meters, face.meter)
	end
	local fold = SleepFoldRules.fold(meters, Theme.Compact.FoldWhole, first)
	local faces: { Face } = {}
	for _, index in fold.whole do
		table.insert(faces, all[index])
	end
	if fold.rest > 0 then
		local isAsleep = SleepRules.stateOf(fold.restMeter) == "Asleep"
		local text = string.format(
			if isAsleep then TEXTS.Rest else TEXTS.More,
			fold.rest,
			percentOf(fold.restMeter)
		)
		table.insert(faces, { meter = fold.restMeter, text = text, hit = worstOf(all, fold.whole) })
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

-- What the bar of an awake beast says: at home, with the cart out, that it needs a Calm, to who has one.
local function awakeText(ctx: ClientContext): string
	local cart = ctx.CartControls.view()
	local waits = cart ~= nil and cart.mode == "out" and OwnPlot.isHome(ctx)
	waits = waits and ctx.TripControls.calmCharges() > 0
	return if waits then TEXTS.AtHome else TEXTS.Awake
end

-- Calls `update` when the cargo changes, when the player hits something and a few times per second, and shakes
-- the bars of `rows` that are restless, or all with a hit, on each frame.
local function follow(
	ctx: ClientContext,
	rows: { Row },
	trove: Packages.Trove,
	hits: SleepHits.Hits,
	update: () -> ()
)
	trove:Connect(ctx.TripControls.CargoChanged, function()
		hits.look()
		update()
	end)
	trove:Connect(ctx.NetClient.Noticed, function(notice: TripTypes.Notice)
		if notice.kind == "bump" then
			hits.bump()
			update()
		end
	end)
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
		phase = Tremble.pass(phase, seconds)
		tremble(rows, phase, hits.jolt(seconds))
		debug.profileend()
	end)
end

-- A function that says which beast of `cargo` wakes up first, and in how many seconds, once there is little time left.
-- It remembers what it said. The first beast of a new player does not wake up: nothing is said of it.
local function counter(
	ctx: ClientContext
): (cargo: { TripTypes.TripBeast }, now: number) -> (number?, string?)
	local id: string?, said: number? = nil, nil
	return function(cargo: { TripTypes.TripBeast }, now: number): (number?, string?)
		-- Reason: a TripBeast is a bar with a name; a list of one is not a list of the other.
		local first = if Speech.isFirstTrip(ctx) then nil else WakeRules.first(cargo :: any, now)
		local beast = if first then cargo[first] else nil
		if beast == nil then
			id, said = nil, nil
			return nil, nil
		end
		said =
			WakeRules.count(SleepRules.emptyAt(beast) - now, if beast.id == id then said else nil)
		id = beast.id
		if said == nil then
			return nil, nil
		end
		return first, string.format(TEXTS.Wakes, said)
	end
end

-- Builds the bars under `parent`, the root of the HUD, and returns the screen's handle.
function SleepBar.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(buildRoot())
	local rows: { Row } = {}
	local place = placer(root, rows)
	local hits, count = SleepHits.new(ctx), counter(ctx)
	local function update()
		local cargo = ctx.TripControls.cargo()
		local serverTime = ctx.deps.serverTime
		local now = if serverTime then serverTime() else 0
		local awake = awakeText(ctx)
		local first, seconds = count(cargo, now)
		local all: { Face } = {}
		for index, beast in cargo do
			local meter = SleepRules.meterAt(beast, now)
			local text = if index == first and seconds then seconds else textOf(meter, awake)
			table.insert(all, { meter = meter, text = text, hit = hits.of(beast.id) })
		end
		local compact = HudLayout.isCompact(parent)
		local faces = facesOf(all, HudLayout.sleepFolds(#cargo, compact), first)
		while #rows < #faces do
			table.insert(rows, buildRow(root, trove))
		end
		place(#faces, #cargo, compact)
		for index, row in rows do
			local face = faces[index]
			row.frame.Visible = face ~= nil
			if face then
				paint(row, face)
			end
		end
		root.Visible = #cargo > 0
	end
	follow(ctx, rows, trove, hits, update)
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
