--!strict
-- TrainingGoal: what the player trains for (J3-T1 of spec 007), over the Stop button while they do: the next
-- beast that turns Easy, how much Speed is left and the very mark that beast will have in the world, or the
-- next rebirth when it is nearer (Rules/TrainRules); while the beast is far, they take turns (spec 012, AZ).
-- Once there it bursts in sparks and turns into a button
-- that takes them off the treadmill and leads them to that beast, or to the one of their goal (spec 012, BK); who stays
-- sees the next one a while later, and so does who trains for a goal of Speed, whom nothing takes away from it.
-- It counts what is left and never the Speed: SpeedCounter and GoalLine say that. In the tutorial its own
-- hint counts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local HaulRules = require(ReplicatedStorage.Shared.Rules.HaulRules)
local TrainRules = require(ReplicatedStorage.Shared.Rules.TrainRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local OwnHaul = require(script.Parent.Parent.OwnHaul)
local CollectionBurst = require(script.Parent.Parent.Panels.CollectionBurst)
local PanelCards = require(script.Parent.Parent.Panels.PanelCards)
local Button = require(script.Parent.Parent.Primitives.Button)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local ProgressBar = require(script.Parent.Parent.Primitives.ProgressBar)
local Theme = require(script.Parent.Parent.Theme)
local HudLayout = require(script.Parent.HudLayout)
local OffTreadmill = require(script.Parent.OffTreadmill)
local TrainingNeeds = require(script.Parent.TrainingNeeds)
local TrainingPortrait = require(script.Parent.TrainingPortrait)

type ClientContext = ClientContext.ClientContext
type Trove = Packages.Trove
type Target = TrainRules.Target

local NAME = "TrainingGoal"
local TEXTS = Copy.Home.Training
local LOOK = Theme.Hud.Training
local TURNS = LOOK.Turns
local TIMING = Theme.Motion
local STOP_HEIGHT = Theme.Sizes.Buttons.Stud.Size.Y
local MIDDLE = Vector2.new(0.5, 0.5)

-- The parts of the screen that change.
type View = {
	read root: Frame,
	read portrait: TrainingPortrait.Portrait,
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

-- What the screen remembers: what each species needs, what the player trains for and since when, whether the
-- card had the turn of the rebirth, and the species they may go for now and until when.
type State = {
	read needsOf: (haul: HaulRules.Haul) -> TrainRules.NeedOf,
	target: Target?,
	since: number,
	isAside: boolean,
	ready: string?,
	readyUntil: number,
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
	local portrait = TrainingPortrait.new(body, trove)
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
	TrainingPortrait.draw(view.portrait, species, ctx)
	view.name.setText(if species then BeastRegistry.get(species).name else TEXTS.Rebirth)
	view.mark.Visible = species ~= nil
	local taken = if species then LOOK.Mark.X + LOOK.Padding / 2 else 0
	view.bar.instance.Size = UDim2.new(1, -taken, 0, LOOK.Bar)
	-- Until the server credits the last point the mark over the beast says no: there is one to go.
	local left = math.max(1, math.ceil(need - speed))
	view.bar.setValue(math.min(speed, need) / need)
	view.bar.setText(string.format(TEXTS.Left, Format.thousands(left)))
end

-- Whether the goal of the line is done on the treadmill, where the player is.
local function isAtGoal(ctx: ClientContext): boolean
	local sending = ctx.GoalControls.sends()
	return sending ~= nil and sending.place == "Treadmill"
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
	local target = TrainRules.next(haul.speed, biomes, rebirths, state.needsOf(haul))
	state.target = target
	if before == nil or target == nil or before.species ~= target.species then
		state.since, state.isAside = now, false
	end
	if before == nil or haul.speed < before.need then
		return false
	end
	if before.species and not isAtGoal(ctx) then
		state.ready, state.readyUntil = before.species, now + LOOK.OfferSeconds
		-- The next one has its whole turn once the offer is gone.
		state.since = state.readyUntil
	end
	return true
end

-- What the card counts at `now`, `seconds` in server time, for a player who trains for `target`: while that is
-- a beast that is far, the next rebirth has a turn after it, too.
local function turnOf(
	state: State,
	ctx: ClientContext,
	target: Target,
	now: number,
	seconds: number
): Target
	local rebirth =
		TrainRules.rebirth(ctx.ProgressControls.speed(), ctx.ProgressControls.rebirths())
	if target.species == nil or rebirth == nil then
		return target
	end
	-- With the Energy Drink, if it runs.
	if ctx.ProgressControls.speedAt(seconds + TURNS.FarSeconds) >= target.need then
		return target
	end
	local isAside = (now - state.since) % (TURNS.Beast + TURNS.Rebirth) >= TURNS.Beast
	return if isAside then rebirth else target
end

-- Whether the player may see it: training, once the tutorial is over, with no window open and nothing that calls elsewhere.
local function isTime(ctx: ClientContext): boolean
	return ctx.ProgressControls.training() ~= nil
		and ctx.TutorialView.view() == nil
		and ctx.PanelControls.current() == nil
		and not OffTreadmill.calls(ctx)
end

-- Has the card of `view` hop when the turn passes to `target`, but for who asked Roblox for less motion.
local function turn(state: State, view: View, target: Target)
	local isAside = target ~= state.target
	if isAside ~= state.isAside then
		state.isAside = isAside
		if not CameraShot.isStill() then
			view.pop.Scale = TURNS.Hop
			view.popIn:Play()
		end
	end
end

-- Leads to the beast of the goal in course or, without one, to one of `species`.
local function lead(ctx: ClientContext, species: string)
	local sending = ctx.GoalControls.sends()
	if sending and sending.place == "Beast" and sending.isGuided then
		ctx.GoalControls.lead()
	else
		ctx.TutorialView.leadTo("Beast", { species = species })
	end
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
		local ready = state.ready
		local seconds = if serverTime then serverTime() else 0
		local target = if state.target then turnOf(state, ctx, state.target, now, seconds) else nil
		shown.root.Visible = isTime(ctx) and (target ~= nil or ready ~= nil)
		shown.offer.Visible, shown.count.Visible = ready ~= nil, ready == nil
		Pulse.toggle(shown, shown.pulsing, ready ~= nil)
		if ready then
			TrainingPortrait.draw(shown.portrait, ready, ctx)
		elseif target then
			count(shown, ctx, target, ctx.ProgressControls.speedAt(seconds))
			turn(state, shown, target)
		end
	end
	local function press()
		local species = state.ready
		if species then
			OffTreadmill.leave(ctx, function()
				lead(ctx, species)
			end)
		end
	end
	return look, press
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
		since = 0,
		isAside = false,
		ready = nil,
		readyUntil = 0,
	}
	local view: View
	local look, press = actionsOf(function(): View
		return view
	end, ctx, state)
	view = build(press, trove)
	trove:Connect(ctx.ProgressControls.TrainingChanged, look)
	trove:Connect(ctx.ProgressControls.SpeedChanged, look)
	trove:Connect(ctx.TutorialView.Changed, look)
	trove:Connect(ctx.GoalControls.Changed, look)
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
