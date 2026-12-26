--!strict
-- NightClock: how long the next night takes to come, always in sight, with a beast in the arms too (spec
-- 007, J1), but on a phone, which has it from the last minute to the dawn: until then it changes nothing of
-- what to do (spec 011, AA). In the last minute it says that a night comes, and with a medal that it brings a
-- Legendary; in the last seconds its moon turns red and beats; at night it says that no beast wakes up, and
-- counts down to the dawn (spec 011, AI). From the dawn of a Golden Moon to that last minute it says so (spec
-- 017, LU); a phone, only for some seconds: after that the golden beasts are what tells of it. It takes no press.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Config = require(ReplicatedStorage.Shared.Config.Night)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local NightTypes = require(ReplicatedStorage.Shared.Types.Night)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local ChatRoom = require(script.Parent.ChatRoom)
local HudLayout = require(script.Parent.HudLayout)
local PhoneCorner = require(script.Parent.PhoneCorner)
local Moon = require(script.Parent.Moon)

type ClientContext = ClientContext.ClientContext

local NAME = "NightClock"
local PLACE = Theme.Night.Clock
-- The screen of Hud/Announcement.
local BANNER = "Announcement"
-- The screen of Hud/CaptureButton, and what fills in it while the player holds.
local CAPTURE, HOLD = "CaptureButton", "ProgressBar"
local MOON = Theme.Night.Moon.Size
local COMPACT = Theme.Compact
local TEXTS = Copy.Night
-- Seconds between two moments that are the same dawn, told by two sums.
local SAME_DAWN = 0.5

-- What the clock reads: the seconds left, what it says under them, whether that is new, which is all that a phone has it
-- for, whether the night is about to fall and whether it brings a Legendary.
type Reading = {
	read seconds: number,
	read caption: string?,
	read isNew: boolean,
	read isAlarm: boolean,
	read isLegendary: boolean,
}

type View = {
	read root: Frame,
	read moon: Moon.Handle,
	read medal: Frame,
	read time: Label.Handle,
	read caption: Label.Handle,
}

local NightClock = {}

-- Whether something the player has is awake: the night does not put it back to sleep, and in a cart it goes on
-- hitting the cage.
local function hasAwake(ctx: ClientContext): boolean
	local serverTime = ctx.deps.serverTime
	local now = if serverTime then serverTime() else 0
	for _, beast in ctx.TripControls.cargo() do
		if SleepRules.meterAt(beast, now) <= 0 then
			return true
		end
	end
	return false
end

-- Whether there are golden beasts to go for until the next night. Not for who learns the game, who has enough to read,
-- nor in a Golden Hour, which has a clock of its own in the plaza.
local function isMoonlit(ctx: ClientContext): boolean
	local controls = ctx.NightControls
	return controls.isGolden()
		and controls.hourPhase() ~= "On"
		and ctx.ClientState.get("tutorial") == nil
end

-- Whether the night of the Golden Moon that counts now ended a moment ago.
local function isMoonNew(ctx: ClientContext): boolean
	local now = ctx.NightControls.now()
	local moon = NightRules.moonOf(now)
	if moon == nil then
		return false
	end
	local _, endsAt = NightRules.spanOf(moon)
	return now < endsAt + PLACE.MoonSeconds
end

-- What the clock says at `moment`: how long until the night falls and, once it does, until it ends. The night that
-- brings a Legendary has a medal beside and counts as any other: that beast comes with its dawn.
local function readingOf(ctx: ClientContext, moment: NightTypes.Moment): Reading
	local controls = ctx.NightControls
	local isNight = moment.phase == "Falling" or moment.phase == "Deep"
	local seconds = if isNight then controls.toDawn() else controls.toNight()
	local isNear = isNight or seconds <= Config.AnnounceSeconds
	local isLegendary = isNear and controls.toLegendary() <= controls.toDawn() + SAME_DAWN
	local caption: string? = nil
	if isNight and not hasAwake(ctx) then
		caption = TEXTS.Asleep
	elseif isNear then
		caption = TEXTS.Night
	elseif isMoonlit(ctx) then
		caption = TEXTS.Moon
	end
	return {
		seconds = seconds,
		caption = caption,
		isNew = isNear or (caption ~= nil and isMoonNew(ctx)),
		isAlarm = moment.phase == "Warning",
		isLegendary = isLegendary,
	}
end

-- `seconds` as a clock does: "1:24".
local function clockOf(seconds: number): string
	local whole = math.floor(seconds)
	return string.format("%d:%02d", whole // 60, whole % 60)
end

local function buildShade(root: Frame): (Frame, UIGradient)
	local shade = Layers.frame("Shade", root)
	shade.BackgroundTransparency = 0
	shade.BackgroundColor3 = Theme.Colors.StrokeDark
	Layers.corner(shade, Theme.Hud.Counter.ShadeCorner)
	local fade = Instance.new("UIGradient")
	fade.Transparency = Theme.Hud.Counter.Shade
	fade.Parent = shade
	return shade, fade
end

-- Puts the clock, `root`, on a phone's `parent`: one more counter, or higher where it would reach Capture, which
-- is as far from the bottom on every phone: over Roblox's jump button, which is as large on all of them. In the
-- very corner while no counter is there.
local function placeOnPhone(root: Frame, parent: Instance, ctx: ClientContext)
	local counter = Theme.Hud.Counter
	local above = if PhoneCorner.hasCounters(ctx, parent) then PLACE.Above else 0
	local capture = HudLayout.sizeOf(parent).Y - COMPACT.CaptureBottom - COMPACT.CaptureTall
	local top = math.min(counter.Margin + above * counter.Step, capture + PLACE.Air - PLACE.Size.Y)
	-- Several times per second: the engine does nothing with a place that is the one it has.
	root.AnchorPoint = Vector2.new(1, 0)
	root.Position = UDim2.new(1, -counter.Margin, 0, top)
end

local function build(parent: Instance, ctx: ClientContext, trove: Packages.Trove): View
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local shade, fade = buildShade(root)
	local moon = Moon.new(root, trove)
	local medal = Icon.new(moon.instance, { name = "Legendary", size = PLACE.Medal })
	Layers.own(trove, medal)
	medal.instance.Name = "Medal"
	medal.instance.AnchorPoint = Vector2.new(0.5, 0.5)
	medal.instance.ZIndex = Layers.Z.Sticker + 1
	local time = Label.new(root, { text = "", size = "body", fill = PLACE.Time })
	local caption = Label.new(root, { text = "", size = "small" })
	Layers.own(trove, time)
	Layers.own(trove, caption)
	time.instance.Name, caption.instance.Name = "Time", "Caption"
	local left = MOON + PLACE.Gap
	for _, label in { time, caption } do
		label.instance.Size = UDim2.new(1, -left, 0, label.instance.Size.Y.Offset)
	end
	local timeTall = time.instance.Size.Y.Offset
	HudLayout.follow(parent, trove, function(compact: boolean)
		if compact then
			placeOnPhone(root, parent, ctx)
		else
			root.AnchorPoint = Vector2.zero
			root.Position = UDim2.fromOffset(PLACE.Left, PLACE.Top)
		end
		root.Size = UDim2.fromOffset(PLACE.Size.X, PLACE.Size.Y)
		shade.Size = UDim2.fromScale(1, 1)
		fade.Rotation = if compact then 180 else 0
		moon.instance.Position =
			UDim2.new(if compact then 1 else 0, if compact then -MOON / 2 else MOON / 2, 0.5, 0)
		-- On the side the words are not.
		medal.instance.Position = UDim2.fromScale(if compact then 0.95 else 0.05, 0.92)
		local x = if compact then 0 else left
		time.instance.Position = UDim2.fromOffset(x, 2)
		caption.instance.Position = UDim2.fromOffset(x, timeTall)
		time.setAlign(if compact then "right" else "left")
		caption.setAlign(if compact then "right" else "left")
	end)
	return {
		root = root,
		moon = moon,
		medal = medal.instance,
		time = time,
		caption = caption,
	}
end

-- Whether `cover`, if it shows, goes over `piece`.
local function isCovered(cover: Instance?, piece: GuiObject): boolean
	if cover == nil or not cover:IsA("GuiObject") or not cover.Visible then
		return false
	end
	local from, to = piece.AbsolutePosition, piece.AbsolutePosition + piece.AbsoluteSize
	local start, stop = cover.AbsolutePosition, cover.AbsolutePosition + cover.AbsoluteSize
	return start.X < to.X and stop.X > from.X and start.Y < to.Y and stop.Y > from.Y
end

-- Whether the bar of a capture goes over what `view` draws now: on the smallest phones there is no room for
-- both, and the capture takes a moment.
local function isUnderCapture(layer: Instance, view: View): boolean
	local capture = layer:FindFirstChild(CAPTURE)
	if capture == nil or not capture:IsA("GuiObject") or not capture.Visible then
		return false
	end
	local bar, caption = capture:FindFirstChild(HOLD), view.caption.instance
	return isCovered(bar, view.moon.instance)
		or isCovered(bar, view.time.instance)
		or (caption.Visible and isCovered(bar, caption))
end

-- Writes `reading` on the clock, whose moon is golden while a Golden Moon still counts. Alone, the time goes at the middle of its height.
local function write(view: View, reading: Reading, isGolden: boolean)
	view.time.setLive(clockOf(reading.seconds))
	local fill = if reading.isAlarm then PLACE.Alarm else PLACE.Time
	view.time.setFill(fill)
	view.caption.instance.Visible = reading.caption ~= nil
	if reading.caption then
		view.caption.setText(reading.caption)
		view.caption.setFill(if reading.isLegendary then PLACE.Legendary else fill)
	end
	local time = view.time.instance
	local top = if reading.caption then 2 else (PLACE.Size.Y - time.Size.Y.Offset) / 2
	time.Position = UDim2.fromOffset(time.Position.X.Offset, top)
	view.moon.setAlarm(reading.isAlarm)
	view.moon.setFace(if reading.isAlarm then "Alarm" elseif isGolden then "Gold" else "Moon")
	view.medal.Visible = reading.isLegendary
end

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function NightClock.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local view = build(parent, ctx, trove)
	local function look()
		local controls = ctx.NightControls
		local reading, compact = readingOf(ctx, controls.moment()), HudLayout.isCompact(parent)
		write(view, reading, controls.isGolden())
		local caption = view.caption.instance
		-- On a narrow screen the banner, which stands in the middle, goes over the words, and it says the same.
		caption.Visible = caption.Visible and not isCovered(parent:FindFirstChild(BANNER), caption)
		if compact then
			placeOnPhone(view.root, parent, ctx)
		end
		view.root.Visible = (reading.isNew or not compact) and not isUnderCapture(parent, view)
	end
	look()
	trove:Connect(ctx.NightControls.PhaseChanged, look)
	local frame, clock = ctx.deps.frame, ctx.deps.clock or os.clock
	if frame then
		local lastLook = clock()
		trove:Connect(frame, function()
			debug.profilebegin(NAME)
			if clock() - lastLook >= PLACE.LookSeconds then
				lastLook = clock()
				look()
			end
			debug.profileend()
		end)
	end
	ChatRoom.keepAside(view.root, parent, trove)
	return table.freeze({
		instance = view.root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return NightClock
