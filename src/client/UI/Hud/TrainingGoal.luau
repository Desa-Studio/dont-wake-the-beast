--!strict
-- TrainingGoal: what the player trains for (J3-T1 of spec 007), over the Stop button while they do: the next
-- beast that turns Easy, how much Speed is left and the very mark that beast will have in the world, or the
-- next rebirth when it is nearer (Rules/TrainRules). Once there it bursts in sparks and turns into a button
-- that takes them off the treadmill and leads them to that beast; who stays sees the next one a while later.
-- It counts what is left and never the Speed: SpeedCounter and GoalLine say that. In the tutorial its own
-- hint counts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local HaulRules = require(ReplicatedStorage.Shared.Rules.HaulRules)
local TrainRules = require(ReplicatedStorage.Shared.Rules.TrainRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local OwnHaul = require(script.Parent.Parent.OwnHaul)
local CollectionBurst = require(script.Parent.Parent.Panels.CollectionBurst)
local CollectionDrawing = require(script.Parent.Parent.Panels.CollectionDrawing)
local PanelCards = require(script.Parent.Parent.Panels.PanelCards)
local Button = require(script.Parent.Parent.Primitives.Button)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local ProgressBar = require(script.Parent.Parent.Primitives.ProgressBar)
local Theme = require(script.Parent.Parent.Theme)
local HudLayout = require(script.Parent.HudLayout)
local TrainingNeeds = require(script.Parent.TrainingNeeds)

type ClientContext = ClientContext.ClientContext
type Trove = Packages.Trove
type Target = TrainRules.Target

local NAME = "TrainingGoal"
local TEXTS = Copy.Home.Training
local LOOK = Theme.Hud.Training
local TIMING = Theme.Motion
local STOP_HEIGHT = Theme.Sizes.Buttons.Stud.Size.Y
local MIDDLE = Vector2.new(0.5, 0.5)
-- The key of the portrait of the next rebirth, which is no species.
local REBIRTH = "Rebirth"
-- How long the treadmill may take to let go of who asked for the way.
local LEAVE_SECONDS = 3

-- The square of the portrait: its color and, in a trove of its own, what is drawn in it now.
type Portrait = {
	read holder: Frame,
	read paint: UIGradient,
	read drawn: Trove,
	drawing: CollectionDrawing.Handle?,
	shows: string?,
}

-- The parts of the screen that change.
type View = {
	read root: Frame,
	read portrait: Portrait,
	-- What counts: the name, the bar and the mark at its end.
	read count: Frame,
	read name: Label.Handle,
	read bar: ProgressBar.Handle,
	read mark: Frame,
	-- What there is once there.
	read button: Button.Handle,
	read offer: Frame,
	read pulsing: UIScale,
	read pop: UIScale,
	read popIn: Tween,
	read burst: () -> (),
	stopPulse: (() -> ())?,
}

-- What the screen remembers: what each species needs, what the player trains for, the species they may go
-- for now and until when, and the one they asked the way to, and when.
type State = {
	read needsOf: (haul: HaulRules.Haul) -> TrainRules.NeedOf,
	target: Target?,
	ready: string?,
	readyUntil: number,
	wanted: string?,
	wantedAt: number,
}

local TrainingGoal = {}

-- A frame in the middle of `parent` that covers it, and its scale.
local function scaler(parent: Frame, name: string): (Frame, UIScale)
	local frame = Layers.frame(name, parent)
	frame.AnchorPoint = MIDDLE
	frame.Position = UDim2.fromScale(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Name = "Scale"
	scale.Parent = frame
	return frame, scale
end

local function buildPortrait(body: Frame, trove: Trove): Portrait
	local side = LOOK.Portrait
	local card =
		PanelCards.new(body, "Portrait", UDim2.fromOffset(side, side), Theme.Rarities.Common.Face)
	card.place.AnchorPoint = Vector2.new(0, 0.5)
	card.place.Position = UDim2.new(0, -LOOK.Outset, 0.5, 0)
	card.place.ZIndex = Layers.Z.Sticker
	local holder = Layers.frame("Drawn", card.face)
	holder.ZIndex = Layers.Z.Text
	return {
		holder = holder,
		paint = card.paint,
		drawn = trove:Extend(),
		drawing = nil,
		shows = nil,
	}
end

-- Has `portrait` show `species`, or the next rebirth for nil.
local function draw(portrait: Portrait, species: string?, ctx: ClientContext)
	local key = species or REBIRTH
	if portrait.shows == key then
		if portrait.drawing then
			-- The meshes of a creature may come after its blocks.
			portrait.drawing.refresh()
		end
		return
	end
	portrait.shows = key
	portrait.drawn:Clean()
	portrait.drawing = nil
	if species then
		portrait.paint.Color = Theme.Rarities[BeastRegistry.get(species).rarity].Face
		local drawing =
			CollectionDrawing.new(portrait.holder, species, ctx.BeastView, portrait.drawn)
		drawing.setFound(true)
		portrait.drawing = drawing
		return
	end
	portrait.paint.Color = Theme.Rarities.Legendary.Face
	local icon = Icon.new(portrait.holder, { name = REBIRTH, size = LOOK.Icon })
	Layers.own(portrait.drawn, icon)
	icon.instance.AnchorPoint = MIDDLE
	icon.instance.Position = UDim2.fromScale(0.5, 0.5)
end

-- The mark the beast will have in the world, at the right end of the bar.
local function buildMark(count: Frame): Frame
	local mark = Layers.frame("Mark", count)
	mark.AnchorPoint = Vector2.new(1, 1)
	mark.Position = UDim2.fromScale(1, 1)
	mark.Size = UDim2.fromOffset(LOOK.Mark.X, LOOK.Mark.Y)
	mark.Rotation = LOOK.MarkTilt
	mark.ZIndex = Layers.Z.Sticker
	Layers.corner(mark, Theme.Sizes.Tag.Corner)
	Layers.stroke(mark, Theme.Colors.StrokeDark, Theme.Sizes.Tag.Stroke)
	Layers.paint(mark, Theme.Colors.Marks.reach)
	Layers.studs(mark, true)
	Layers.line(mark, Theme.Sizes.Bevel.Inset, Theme.Colors.White, Theme.Sizes.Bevel.Fade)
	Layers.text(mark, {
		name = "Text",
		text = Copy.Hud.Marks.reach,
		font = Theme.Fonts.Hud,
		size = LOOK.MarkText,
		stroke = Theme.Sizes.Tag.TextStroke,
		tint = Theme.Colors.StrokeDark,
		extruded = true,
	})
	return mark
end

-- The card with the name over the bar, right of the portrait.
local function buildCount(
	body: Frame,
	trove: Trove
): (Frame, Label.Handle, ProgressBar.Handle, Frame)
	local card = PanelCards.new(body, "Count", UDim2.fromScale(1, 1), LOOK.Face)
	local left = LOOK.Portrait - LOOK.Outset + LOOK.Padding
	local words = Layers.frame("Words", card.face)
	words.Position = UDim2.fromOffset(left, LOOK.Padding / 2)
	words.Size = UDim2.new(1, -(left + LOOK.Padding), 1, -(LOOK.Padding * 1.5))
	words.ZIndex = Layers.Z.Text
	local name = Label.new(words, { text = "", size = "small", align = "left" })
	Layers.own(trove, name)
	name.instance.Name = "Name"
	name.instance.Size = UDim2.new(1, 0, 0, LOOK.Name)
	local bar = ProgressBar.new(words, { tone = "calm" })
	Layers.own(trove, bar)
	bar.instance.AnchorPoint = Vector2.new(0, 1)
	bar.instance.Position = UDim2.fromScale(0, 1)
	return card.place, name, bar, buildMark(words)
end

-- The button that leads to the beast, where the card was, and what of it pulses.
local function buildOffer(
	body: Frame,
	onPress: () -> (),
	trove: Trove
): (Frame, UIScale, Button.Handle)
	local place = Layers.frame("Offer", body)
	place.AnchorPoint = Vector2.new(1, 0.5)
	place.Position = UDim2.fromScale(1, 0.5)
	place.Size = UDim2.fromOffset(LOOK.Button.X, LOOK.Button.Y)
	place.Visible = false
	local holder, pulsing = scaler(place, "Holder")
	local button = Button.new(holder, {
		text = TEXTS.GetIt,
		theme = "green",
		style = "Stud",
		icon = "Paw",
		onActivated = onPress,
	})
	Layers.own(trove, button)
	button.instance.Name = "GetItButton"
	button.instance.Size = UDim2.fromScale(1, 1)
	return place, pulsing, button
end

local function build(onPress: () -> (), trove: Trove): View
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	root.AnchorPoint = Vector2.new(0.5, 1)
	root.Size = UDim2.fromOffset(LOOK.Size.X, LOOK.Size.Y)
	root.Visible = false
	local body, pop = scaler(root, "Body")
	local count, name, bar, mark = buildCount(body, trove)
	local offer, pulsing, button = buildOffer(body, onPress, trove)
	local portrait = buildPortrait(body, trove)
	local view: View = {
		root = root,
		portrait = portrait,
		count = count,
		name = name,
		bar = bar,
		mark = mark,
		button = button,
		offer = offer,
		pulsing = pulsing,
		pop = pop,
		popIn = trove:Add(TweenService:Create(pop, TIMING.ToastIn, { Scale = 1 })),
		burst = CollectionBurst.new(body, trove),
		stopPulse = nil,
	}
	trove:Add(function()
		Pulse.toggle(view, pulsing, false)
	end)
	return view
end

-- Shows how far the player, whose Speed is `speed` now, is from `target`.
local function count(view: View, ctx: ClientContext, target: Target, speed: number)
	local species, need = target.species, target.need
	draw(view.portrait, species, ctx)
	view.name.setText(if species then BeastRegistry.get(species).name else TEXTS.Rebirth)
	view.mark.Visible = species ~= nil
	local taken = if species then LOOK.Mark.X + LOOK.Padding / 2 else 0
	view.bar.instance.Size = UDim2.new(1, -taken, 0, LOOK.Bar)
	-- Until the server credits the last point the mark over the beast says no: there is one to go.
	local left = math.max(1, math.ceil(need - speed))
	view.bar.setValue(math.min(speed, need) / need)
	view.bar.setText(string.format(TEXTS.Left, Format.thousands(left)))
end

-- Has `state` remember what the player trains for with the Speed the server credited; whether they have
-- just got to what it was.
local function aim(state: State, ctx: ClientContext, now: number): boolean
	local haul = OwnHaul.of(ctx)
	if haul == nil then
		state.target = nil
		return false
	end
	local before = state.target
	local biomes, rebirths = ctx.BiomeControls.owned(), ctx.ProgressControls.rebirths()
	state.target = TrainRules.next(haul.speed, biomes, rebirths, state.needsOf(haul))
	if before == nil or haul.speed < before.need then
		return false
	end
	if before.species then
		state.ready, state.readyUntil = before.species, now + LOOK.OfferSeconds
	end
	return true
end

-- Whether the player may see it: training, once the tutorial is over and with no window open.
local function isTime(ctx: ClientContext): boolean
	return ctx.ProgressControls.training() ~= nil
		and ctx.TutorialView.view() == nil
		and ctx.PanelControls.current() == nil
end

-- What draws `view` as the player has it now, and what a press of its button does.
local function actionsOf(view: () -> View, ctx: ClientContext, state: State): (() -> (), () -> ())
	local clock, serverTime = ctx.deps.clock or os.clock, ctx.deps.serverTime
	local function look()
		local shown, now = view(), clock()
		if not ctx.ProgressControls.training() then
			state.target, state.ready = nil, nil
		elseif aim(state, ctx, now) then
			shown.pop.Scale = TIMING.Toast.InScale
			shown.popIn:Play()
			shown.burst()
		end
		if state.ready and now >= state.readyUntil then
			state.ready = nil
		end
		local target, ready = state.target, state.ready
		shown.root.Visible = isTime(ctx) and (target ~= nil or ready ~= nil)
		shown.offer.Visible, shown.count.Visible = ready ~= nil, ready == nil
		Pulse.toggle(shown, shown.pulsing, ready ~= nil)
		if ready then
			draw(shown.portrait, ready, ctx)
		elseif target then
			local seconds = if serverTime then serverTime() else 0
			count(shown, ctx, target, ctx.ProgressControls.speedAt(seconds))
		end
	end
	local function press()
		if state.ready then
			state.wanted, state.wantedAt = state.ready, clock()
			ctx.ProgressControls.dismount()
		end
	end
	return look, press
end

-- Leads the player to the beast they asked for, once they are off the treadmill: from there nobody follows
-- an arrow.
local function lead(state: State, ctx: ClientContext)
	local wanted, clock = state.wanted, ctx.deps.clock or os.clock
	if wanted and not ctx.ProgressControls.training() then
		state.wanted = nil
		if clock() - state.wantedAt <= LEAVE_SECONDS then
			ctx.TutorialView.leadTo("Beast", { species = wanted })
		end
	end
end

-- Calls `look` a few times per second while the player trains: their Speed grows without an event.
local function followTime(ctx: ClientContext, trove: Trove, look: () -> ())
	local clock, frame = ctx.deps.clock, ctx.deps.frame
	if clock and frame then
		local lastLook = clock()
		trove:Connect(frame, function()
			debug.profilebegin(NAME)
			if clock() - lastLook >= Theme.Progress.CheckSeconds then
				lastLook = clock()
				if ctx.ProgressControls.training() then
					look()
				end
			end
			debug.profileend()
		end)
	end
end

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function TrainingGoal.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local state: State = {
		needsOf = TrainingNeeds.new(),
		target = nil,
		ready = nil,
		readyUntil = 0,
		wanted = nil,
		wantedAt = 0,
	}
	local view: View
	local look, press = actionsOf(function(): View
		return view
	end, ctx, state)
	view = build(press, trove)
	trove:Connect(ctx.ProgressControls.TrainingChanged, function()
		lead(state, ctx)
		look()
	end)
	trove:Connect(ctx.ProgressControls.SpeedChanged, look)
	trove:Connect(ctx.TutorialView.Changed, look)
	trove:Connect(ctx.PanelControls.Changed, look)
	followTime(ctx, trove, look)
	HudLayout.follow(parent, trove, function(compact: boolean)
		local bottom = if compact then Theme.Compact.PromptBottom else Theme.Progress.PromptBottom
		view.root.Position = UDim2.new(0.5, 0, 1, -(bottom + STOP_HEIGHT + LOOK.Gap))
	end)
	look()
	view.root.Parent = parent
	return table.freeze({
		instance = view.root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return TrainingGoal
