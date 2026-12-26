--!strict
-- TrainBubble: something to do while the player trains (spec 009, line E): now and then a bubble floats up
-- beside the runner, at one side and then at the other, with the Speed it gives. Popping it, with a finger,
-- the mouse or a key, bursts it and asks the server for that Speed; one that is let go takes nothing away. One
-- of every few is golden: larger, it wobbles, gives more and pops in papers over the runner (spec 012, AZ).
-- Who never popped one reads on it to tap it. Rules/BubbleRules says when each comes out. The tutorial, the windows and a Second Chance have the screen
-- for themselves.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local BubbleRules = require(ReplicatedStorage.Shared.Rules.BubbleRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Motion = require(script.Parent.Parent.Motion)
local CollectionBurst = require(script.Parent.Parent.Panels.CollectionBurst)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local KeyHint = require(script.Parent.Parent.Primitives.KeyHint)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local HudLayout = require(script.Parent.HudLayout)
local OffTreadmill = require(script.Parent.OffTreadmill)

type ClientContext = ClientContext.ClientContext
type Trove = Packages.Trove

local NAME = "TrainBubble"
local LOOK = Theme.Hud.Bubble
local GOLDEN = LOOK.Golden
local TAP = Copy.Home.Training.Tap
local SECONDS = Treadmill.Bubbles.Seconds
local COLORS = Theme.Colors
local MIDDLE = Vector2.new(0.5, 0.5)
local CENTER = UDim2.fromScale(0.5, 0.5)
-- The action whose key pops it: on a treadmill there is no beast to save, and the offer to save one that
-- just got away takes the bubble's place.
local ACTION: ClientContext.GameAction = "SaveBeast"

type Ring = {
	read frame: Frame,
	read scale: UIScale,
	read stroke: UIStroke,
	read colors: UIGradient,
}

type View = {
	read root: Frame,
	read button: ImageButton,
	-- The rim of the bubble, which swells and shrinks, and the colors of its glass.
	read glass: Ring,
	read face: UIGradient,
	read text: Layers.Text,
	-- What it gave, which goes up from where it was.
	read gained: Layers.Text,
	-- The rim of the one that bursts, which opens and fades.
	read ring: Ring,
	read burst: () -> (),
	-- Since when the bubbles are counted, the one that shows and the last one popped.
	from: number?,
	number: number,
	popped: number,
	-- What it gives and what it says: that, or to tap it. And whether the player popped one of this
	-- training, which the server may still have to hear of.
	gain: number,
	says: string,
	hasPopped: boolean,
	-- When the last one was popped, while it still says what it gave.
	poppedAt: number?,
	compact: boolean,
}

local TrainBubble = {}

local function lettering(parent: Frame, name: string, size: number): Layers.Text
	return Layers.text(parent, {
		name = name,
		text = "",
		font = Theme.Fonts.Hud,
		size = size,
		stroke = LOOK.TextStroke,
		tint = COLORS.StrokeDark,
		extruded = true,
	})
end

-- A round spot of light on the glass, `side` px wide at `at`.
local function glint(glass: Frame, side: Vector2, at: UDim2)
	local spot = Layers.frame("Glint", glass)
	spot.AnchorPoint = MIDDLE
	spot.Position = at
	spot.Size = UDim2.fromOffset(side.X, side.Y)
	spot.Rotation = LOOK.GlintTilt
	spot.BackgroundColor3 = COLORS.White
	spot.BackgroundTransparency = LOOK.GlintFade
	spot.ZIndex = Layers.Z.Gloss
	Layers.corner(spot, side.Y)
end

-- A circle as large as a bubble with a rim of many colors.
local function buildRim(parent: Frame, name: string): Ring
	local frame = Layers.frame(name, parent)
	frame.AnchorPoint = MIDDLE
	frame.Position = CENTER
	frame.Size = UDim2.fromOffset(LOOK.Size, LOOK.Size)
	Layers.corner(frame, LOOK.Size / 2)
	local stroke = Layers.stroke(frame, COLORS.White, LOOK.Stroke)
	local colors = Instance.new("UIGradient")
	colors.Color = LOOK.Rim
	colors.Rotation = LOOK.RimTurn
	colors.Parent = stroke
	local scale = Instance.new("UIScale")
	scale.Parent = frame
	return { frame = frame, scale = scale, stroke = stroke, colors = colors }
end

-- The bubble in `body`: tinted glass with a rim of many colors and two spots of light, and in it the icon of
-- the Speed over what it gives.
local function buildGlass(body: Frame, trove: Trove): (Ring, UIGradient, Layers.Text)
	local rim = buildRim(body, "Glass")
	local glass = rim.frame
	local face = Layers.paint(glass, LOOK.Face)
	face.Transparency = LOOK.FaceFade
	glint(glass, LOOK.Glint, UDim2.fromScale(0.3, 0.2))
	glint(glass, LOOK.GlintSmall, UDim2.fromScale(0.78, 0.76))
	local icon = Icon.new(glass, { name = "Speed", size = LOOK.Icon })
	Layers.own(trove, icon)
	icon.instance.AnchorPoint = MIDDLE
	icon.instance.Position = UDim2.fromScale(0.5, LOOK.IconAt)
	icon.instance.ZIndex = Layers.Z.Line
	local text = lettering(glass, "Gain", LOOK.Text)
	text.box.AnchorPoint = MIDDLE
	text.box.Position = UDim2.fromScale(0.5, LOOK.TextAt)
	text.box.Size = UDim2.new(1, 0, 0, LOOK.TextBox)
	return rim, face, text
end

-- What is left of a bubble that burst: what it gave and its rim.
local function buildRemains(root: Frame): (Layers.Text, Ring)
	local gained = lettering(root, "Gained", LOOK.Gained)
	gained.box.AnchorPoint = MIDDLE
	gained.box.Size = UDim2.fromOffset(LOOK.GainedWidth, LOOK.Touch)
	gained.box.Visible = false
	local ring = buildRim(root, "Ring")
	ring.frame.Visible = false
	return gained, ring
end

local function build(onPop: () -> (), trove: Trove): View
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	root.AnchorPoint = MIDDLE
	root.Size = UDim2.fromOffset(LOOK.Touch, LOOK.Touch)
	root.Visible = false
	local pressable =
		Layers.pressable("BubbleButton", Vector2.new(LOOK.Touch, LOOK.Touch), LOOK.Touch / 2)
	local button: ImageButton = trove:Add(pressable.button)
	trove:Add(pressable.ring)
	-- It leaves on its own: the focus of a gamepad would be left on nothing. That has a key for it.
	button.Selectable = false
	local glass, face, text = buildGlass(pressable.body, trove)
	-- Silent: it pops, it does not click.
	local motion = Motion.bindButton({
		instance = button,
		scale = pressable.scale,
		trove = trove,
		silent = true,
	})
	Layers.wire(button, trove, {
		hover = motion.hover,
		press = motion.press,
		release = motion.release,
		activate = function(inputType: Enum.UserInputType?)
			motion.tap(inputType)
			onPop()
		end,
	})
	button.Parent = root
	local gained, ring = buildRemains(root)
	return {
		root = root,
		button = button,
		glass = glass,
		face = face,
		text = text,
		gained = gained,
		ring = ring,
		burst = CollectionBurst.new(root, trove),
		from = nil,
		number = 0,
		popped = 0,
		gain = 0,
		says = "",
		hasPopped = false,
		poppedAt = nil,
		compact = false,
	}
end

-- Whether a bubble may show: once the tutorial is over, with no window open, no beast to save and nothing that calls
-- off the treadmill.
local function isTime(ctx: ClientContext, layer: Instance): boolean
	return ctx.TutorialView.view() == nil
		and ctx.PanelControls.current() == nil
		and not HudLayout.offerShows(layer)
		and not OffTreadmill.calls(ctx)
end

-- Has the bubble of `view` say what it gives at `now`, since an Energy Drink may start or end meanwhile, or
-- that it is there to be tapped, to who never popped one.
local function say(view: View, ctx: ClientContext, now: number)
	local training = ctx.ProgressControls.training()
	if training then
		view.gain = BubbleRules.gain(training, now, view.number)
	end
	local needsTip = ctx.ProgressControls.needsBubbleTip() and not view.hasPopped
	local says = if needsTip then TAP else `+{Format.short(view.gain)}`
	if says ~= view.says then
		view.says = says
		Layers.write(view.text, says)
	end
end

-- Paints the glass as bubble `number` has it: in gold, or not.
local function paint(view: View, number: number)
	local colors = if BubbleRules.isGolden(number) then GOLDEN else LOOK
	view.face.Color, view.face.Transparency = colors.Face, colors.FaceFade
	view.glass.colors.Color, view.ring.colors.Color = colors.Rim, colors.Rim
end

-- How large a bubble is when it has been out for `age` seconds: it springs in and shrinks away.
local function swellAt(age: number): number
	local comes = math.min(age / LOOK.In, 1)
	local goes = math.clamp((SECONDS - age) / LOOK.Out, 0, 1)
	return goes * TweenService:GetValue(comes, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
end

-- Puts the bubble that shows where it is `age` seconds after it came out: it goes up and sways, or stays
-- halfway for who asked Roblox for less motion.
local function place(view: View, age: number)
	local isStill = CameraShot.isStill()
	local way = if isStill then 0.5 else age / SECONDS
	local where = if view.compact then LOOK.Compact else LOOK.Big
	local side = if view.number % 2 == 1 then 1 else -1
	local sway = if isStill then 0 else LOOK.Sway * math.sin(age * LOOK.SwayPace)
	view.root.Position =
		UDim2.new(0.5, side * where.Side + sway, where.From + (where.To - where.From) * way, 0)
	local size = 1
	if BubbleRules.isGolden(view.number) then
		local wobble = if isStill then 0 else GOLDEN.Wobble * math.sin(age * GOLDEN.Pace)
		size = GOLDEN.Grow * (1 + wobble)
	end
	view.glass.scale.Scale = swellAt(age) * size
end

-- Opens the ring of the last bubble `age` seconds after it burst.
local function openRing(view: View, age: number)
	local share, ring = age / LOOK.RingSeconds, view.ring
	ring.frame.Visible = share < 1 and not CameraShot.isStill()
	ring.scale.Scale = 1 + LOOK.RingGrowth * share
	ring.stroke.Transparency = math.min(share, 1)
end

-- Goes on saying what the last bubble gave, at `now`; whether it still does.
local function sayGained(view: View, now: number): boolean
	local since = view.poppedAt
	if since == nil then
		return false
	end
	local share = (now - since) / LOOK.GainedSeconds
	if share >= 1 then
		view.poppedAt = nil
		return false
	end
	local rise = if CameraShot.isStill() then 0 else LOOK.GainedRise * share
	openRing(view, now - since)
	view.gained.box.Position = UDim2.new(0.5, 0, 0.5, -rise)
	return true
end

-- Shows what there is of the bubbles at `now`.
local function look(view: View, ctx: ClientContext, layer: Instance, now: number)
	local from = ctx.ProgressControls.bubblesFrom()
	if from ~= view.from then
		view.from, view.number, view.popped, view.hasPopped = from, 0, 0, false
	end
	local isSaying = sayGained(view, now)
	local age = if from and isTime(ctx, layer) then BubbleRules.ageAt(from, now) else nil
	local number = if from and age then BubbleRules.numberAt(from, now) else 0
	local isOut = age ~= nil and number > view.popped
	if age and isOut then
		if number ~= view.number then
			view.number = number
			paint(view, number)
		end
		say(view, ctx, now)
		place(view, age)
	end
	view.button.Visible = isOut
	view.gained.box.Visible = isSaying
	view.root.Visible = isOut or isSaying
end

-- Pops the bubble that shows at `now`, if any.
local function pop(view: View, ctx: ClientContext, now: number)
	if not (view.button.Visible and Motion.isShown(view.button)) then
		return
	end
	view.popped, view.poppedAt, view.hasPopped = view.number, now, true
	Layers.write(view.gained, `+{Format.short(view.gain)}`)
	if ctx.SettingsControls.detail() ~= "Low" then
		view.burst()
	end
	local ownPosition = ctx.deps.ownPosition
	local here = if ownPosition then ownPosition() else nil
	if here and BubbleRules.isGolden(view.number) then
		ctx.Effects.cheer(CFrame.new(here), GOLDEN.Papers)
	end
	ctx.ProgressControls.popBubble(view.number)
end

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function TrainBubble.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local serverTime = ctx.deps.serverTime
	local function now(): number
		return if serverTime then serverTime() else 0
	end
	local view: View
	local function onPop()
		look(view, ctx, parent, now())
		pop(view, ctx, now())
		look(view, ctx, parent, now())
	end
	view = build(onPop, trove)
	local hint = KeyHint.new(view.button, ctx, ACTION)
	Layers.own(trove, hint)
	hint.instance.Position = UDim2.fromOffset(LOOK.Key, LOOK.Key)
	trove:Connect(ctx.Input.ActionBegan, function(action: ClientContext.GameAction)
		if action == ACTION then
			onPop()
		end
	end)
	local frame = ctx.deps.frame
	if frame then
		trove:Connect(frame, function()
			-- Nothing to look at for who does not train, once the last one is gone.
			if view.root.Visible or ctx.ProgressControls.bubblesFrom() then
				debug.profilebegin(NAME)
				look(view, ctx, parent, now())
				debug.profileend()
			end
		end)
	end
	HudLayout.follow(parent, trove, function(compact: boolean)
		view.compact = compact
	end)
	view.root.Parent = parent
	return table.freeze({
		instance = view.root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return TrainBubble
