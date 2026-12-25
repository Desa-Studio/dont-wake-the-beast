--!strict
-- GiantBar: what everybody is told of the giant that wakes up (spec 007, G1), where the game speaks: its
-- name, the calm all of them gave it so far, how many are at it and, from far away, which way it is. Its
-- eye opens beside it. Who carries a beast reads one short line alone: nothing of their trip changes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Config = require(ReplicatedStorage.Shared.Config.Giant)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local GiantRules = require(ReplicatedStorage.Shared.Rules.GiantRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local GiantTypes = require(ReplicatedStorage.Shared.Types.Giant)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local ProgressBar = require(script.Parent.Parent.Primitives.ProgressBar)
local Theme = require(script.Parent.Parent.Theme)
local GiantEye = require(script.Parent.GiantEye)
local HudLayout = require(script.Parent.HudLayout)
local Speech = require(script.Parent.Speech)

type ClientContext = ClientContext.ClientContext

local NAME = "GiantBar"
local LINE_NAME = "GiantLine"
local TEXTS = Copy.Giant
local PLACE = Theme.Giant.Bar

-- What the bar reads now. `turn` is which way it is, in degrees from straight ahead; nil when the player
-- is there or it does not matter any more.
type Reading = {
	read title: string,
	-- What who has a beast in the arms, or is in the tutorial, reads in place of the title, if it is another thing.
	read line: string?,
	read fill: ColorSequence,
	read note: string,
	-- How full the bar is; nil when there is nothing to fill, and then there is only the note.
	read share: number?,
	read turn: number?,
}

type View = {
	read root: Frame,
	-- What is read with a beast in the arms or in the tutorial, in place of all the rest.
	read line: Frame,
	read lineText: Layers.Text,
	read eye: GiantEye.Handle,
	read title: Layers.Text,
	read bar: ProgressBar.Handle,
	-- The note, where the bar would be, when there is none.
	read note: Layers.Text,
	read arrow: Frame,
}

local GiantBar = {}

-- How far the player is from the giant `name` and which way it is from where they look; nil by it.
local function wayTo(ctx: ClientContext, name: string): (number?, number?)
	local ownPosition, cameraPosition = ctx.deps.ownPosition, ctx.deps.cameraPosition
	local here = if ownPosition then ownPosition() else nil
	if here == nil or GiantRules.canCalm(name, here) then
		return nil, nil
	end
	local spot = GiantRules.nearestSpot(name, here)
	local way = spot - Vector2.new(here.X, here.Z)
	local camera = if cameraPosition then cameraPosition() else nil
	local ahead = if camera
		then Vector2.new(here.X - camera.X, here.Z - camera.Z)
		else Vector2.new(0, -1)
	local turn = math.atan2(way.Y, way.X) - math.atan2(ahead.Y, ahead.X)
	return way.Magnitude, math.deg(turn)
end

-- What it says while it wakes up, or is about to.
local function wakingOf(ctx: ClientContext, view: GiantTypes.GiantView): Reading
	local controls = ctx.GiantControls
	local isWaking = controls.stage() == "Waking"
	local distance, turn = wayTo(ctx, view.name)
	local count = view.bar.rate
	local note = if distance
		then string.format(TEXTS.Far, math.round(distance / 5) * 5)
		elseif controls.calming() and GiantRules.isPaid(controls.helped()) then string.format(
			TEXTS.Ready,
			count
		)
		elseif isWaking and controls.offers() and not controls.calming() then TEXTS.Near
		elseif count > 0 then string.format(TEXTS.Helping, count)
		elseif not isWaking then TEXTS.Soon
		else ""
	local name = TEXTS.Names[view.name]
	return {
		title = string.format(if isWaking then TEXTS.Calm else TEXTS.Stirring, name),
		line = if isWaking then string.format(TEXTS.Awake, name) else nil,
		fill = PLACE.Waking,
		note = note,
		share = if isWaking then controls.calmShare() else nil,
		turn = turn,
	}
end

-- What it says of its ending, `since` seconds after it.
local function endingOf(view: GiantTypes.GiantView, since: number): Reading
	if view.ending == "Calmed" then
		return {
			title = string.format(TEXTS.Asleep, TEXTS.Names[view.name]),
			fill = PLACE.Asleep,
			note = if view.paid
				then string.format(TEXTS.Paid, Format.short(view.paid))
				else TEXTS.Deep,
			share = 1,
		}
	end
	local isItching = since < Config.SneezeSeconds
	return {
		title = if isItching then TEXTS.Itch else TEXTS.Sneeze,
		fill = PLACE.Sneezed,
		note = if isItching then "" else TEXTS.Harmless,
	}
end

-- The arrow that turns to the giant: two bars that meet at its tip.
local function buildArrow(root: Frame): Frame
	local arrow = Layers.frame("Arrow", root)
	arrow.AnchorPoint = Vector2.new(0.5, 0.5)
	arrow.Size = UDim2.fromOffset(PLACE.Arrow, PLACE.Arrow)
	arrow.ZIndex = Layers.Z.Sticker
	for _, side in { -1, 1 } do
		local bar = Layers.frame("Side", arrow)
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.fromScale(0.5 + side * 0.2, 0.45)
		bar.Size = UDim2.fromScale(0.72, 0.3)
		bar.Rotation = side * 45
		bar.BackgroundTransparency = 0
		Layers.corner(bar, 3)
		Layers.paint(bar, PLACE.Waking)
		Layers.stroke(bar, PLACE.Outline, 2)
	end
	return arrow
end

-- A line of `size` px letters that fills `parent`.
local function lineOf(parent: Frame, size: number): Layers.Text
	local text = Layers.text(parent, {
		name = "Title",
		text = "",
		font = Theme.Fonts.Heavy,
		size = size,
		stroke = PLACE.Stroke,
		tint = PLACE.Outline,
		extruded = true,
		fill = PLACE.Waking,
	})
	text.box.Size = UDim2.fromScale(1, 1)
	return text
end

local function build(parent: Instance, trove: Packages.Trove): View
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local line: Frame = trove:Add(Layers.frame(LINE_NAME, nil))
	root.Visible, line.Visible = false, false
	local eye = GiantEye.new(root)
	eye.instance.AnchorPoint = Vector2.new(0, 0.5)
	eye.instance.Position = UDim2.fromScale(0, 0.5)
	eye.instance.Size = UDim2.fromOffset(PLACE.Eye, PLACE.Eye)
	eye.instance.ZIndex = Layers.Z.Sticker
	local start = PLACE.Eye + PLACE.Gap
	local title = lineOf(root, PLACE.Text)
	title.box.AnchorPoint = Vector2.zero
	title.box.Position = UDim2.fromOffset(start, 0)
	title.box.Size = UDim2.new(1, -start, 0, PLACE.Title)
	local bar = ProgressBar.new(root, { tone = "calm" })
	Layers.own(trove, bar)
	bar.instance.AnchorPoint = Vector2.new(0, 1)
	bar.instance.Position = UDim2.new(0, start, 1, 0)
	bar.instance.Size = UDim2.new(1, -start, 0, PLACE.Track)
	local note = lineOf(root, PLACE.LineText)
	note.box.AnchorPoint = Vector2.new(0, 1)
	note.box.Position, note.box.Size = bar.instance.Position, bar.instance.Size
	local arrow = buildArrow(root)
	arrow.Position = UDim2.new(1, -PLACE.Arrow * 0.8, 1, -PLACE.Track / 2)
	root.Parent, line.Parent = parent, parent
	return {
		root = root,
		line = line,
		lineText = lineOf(line, PLACE.LineText),
		eye = eye,
		title = title,
		bar = bar,
		note = note,
		arrow = arrow,
	}
end

local function writeLine(text: Layers.Text, words: string, fill: ColorSequence)
	if text.front.Text ~= words then
		Layers.write(text, words)
	end
	local gradient = text.front:FindFirstChildOfClass("UIGradient")
	if gradient then
		gradient.Color = fill
	end
end

local function write(view: View, reading: Reading)
	writeLine(view.title, reading.title, reading.fill)
	writeLine(view.lineText, reading.line or reading.title, reading.fill)
	local share = reading.share
	view.bar.instance.Visible = share ~= nil
	view.note.box.Visible = share == nil
	if share then
		view.bar.setValue(share)
		view.bar.setText(reading.note)
	else
		writeLine(view.note, reading.note, reading.fill)
	end
	view.arrow.Visible = reading.turn ~= nil
	view.arrow.Rotation = reading.turn or 0
end

-- Calls `look` every LookSeconds and moves the lids of the eye in every frame it is in sight.
local function follow(ctx: ClientContext, view: View, trove: Packages.Trove, look: () -> ())
	local frame = ctx.deps.frame
	if frame == nil then
		return
	end
	local clock = ctx.deps.clock or os.clock
	local lastLook = clock()
	trove:Connect(frame, function(seconds: number)
		if ctx.GiantControls.view() == nil then
			return
		end
		debug.profilebegin(NAME)
		if clock() - lastLook >= PLACE.LookSeconds then
			lastLook = clock()
			look()
		end
		if view.root.Visible then
			view.eye.setOpen(ctx.GiantControls.eyeOpen(), seconds)
		end
		debug.profileend()
	end)
end

-- Returns what says whether `giant` is news still: for a moment when it is first seen, and when it ends. To
-- who is in the tutorial it tells only that, why the ground beats: the rest of the time their step speaks.
local function newsOf(ctx: ClientContext): (giant: GiantTypes.GiantView?) -> boolean
	local clock = ctx.deps.clock or os.clock
	local topic: string?, since = nil, 0
	return function(giant: GiantTypes.GiantView?): boolean
		local now = if giant then giant.ending or "Awake" else nil
		if now ~= topic then
			topic, since = now, clock()
		end
		return topic ~= nil and clock() - since < PLACE.NewsSeconds
	end
end

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function GiantBar.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local view = build(parent, trove)
	local voice: Speech.Voice
	local isNews = newsOf(ctx)
	local function look()
		local giant = ctx.GiantControls.view()
		local isFresh, isLearning = isNews(giant), ctx.TutorialView.view() ~= nil
		local wants = giant ~= nil and (isFresh or not isLearning)
		voice.want(wants)
		local shows = wants and voice.may()
		local isLine = isLearning or #ctx.TripControls.cargo() > 0
		view.root.Visible = shows and not isLine
		view.line.Visible = shows and isLine
		if giant and shows then
			local clock = ctx.deps.serverTime or ctx.deps.clock or os.clock
			local reading = if giant.ending
				then endingOf(giant, clock() - (giant.endedAt or 0))
				else wakingOf(ctx, giant)
			write(view, reading)
		end
	end
	voice = Speech.join(parent, ctx, "Giant", trove, look)
	HudLayout.followSpeech(view.root, parent, ctx, PLACE.Size, trove)
	HudLayout.followSpeech(view.line, parent, ctx, PLACE.Line, trove)
	trove:Connect(ctx.GiantControls.Changed, look)
	trove:Connect(ctx.TripControls.CargoChanged, look)
	trove:Connect(ctx.TutorialView.Changed, look)
	follow(ctx, view, trove, look)
	look()
	return table.freeze({
		instance = view.root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return GiantBar
