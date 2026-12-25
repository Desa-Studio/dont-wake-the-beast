--!strict
-- GoalLine: what the player should do next once the tutorial is over (specs 006 and 009), where the tutorial spoke:
-- one goal, with a bar of how far they are. A press leads there with the arrow. A goal that is met turns
-- green and a press pays it; with nothing to claim, who can rebirth reads that instead. It goes away with a
-- beast in the arms and, for who trains, when it is done elsewhere: Hud/TrainingGoal says then what for. It is
-- the last of those who speak at the top center (Hud/Speech).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Goal = require(ReplicatedStorage.Shared.Types.Goal)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Button = require(script.Parent.Parent.Primitives.Button)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local ProgressBar = require(script.Parent.Parent.Primitives.ProgressBar)
local Toast = require(script.Parent.Parent.Primitives.Toast)
local Refusal = require(script.Parent.Parent.Refusal)
local Theme = require(script.Parent.Parent.Theme)
local HudLayout = require(script.Parent.HudLayout)
local Speech = require(script.Parent.Speech)

type ClientContext = ClientContext.ClientContext

local NAME = "GoalLine"
local TEXTS = Copy.Goals
local PLACE = Theme.Hud.Goal
local TIMING = Theme.Motion
-- The icon of each kind of goal; one of a biome has that of the biome.
local ICONS: { [Goal.Kind]: string } = {
	beasts = "Paw",
	speed = "Speed",
	upgrades = "Upgrades",
	cart = "Cart",
	epic = "Paw",
	biome = "Meadow",
	beastOf = "Paw",
	rebirths = "Rebirth",
	mutant = "Sparkles",
	legendary = "Legendary",
	species = "Index",
	fullPen = "Paw",
	giant = "Calm",
	drink = "EnergyDrink",
	help = "Calm",
	errand = "Paw",
}
table.freeze(ICONS)
-- The kinds with nothing to count: the bar would only say none or all, or what Hud/RebirthMeter says.
local AT_ONCE: { [Goal.Kind]: boolean } = { rebirths = true }
table.freeze(AT_ONCE)
-- The kinds that wear the icon of their biome, when they have one.
local IS_PLACE: { [Goal.Kind]: boolean } = { biome = true, errand = true }
table.freeze(IS_PLACE)
-- The errands that wear another icon than the paw.
local TASK_ICONS: { [string]: string } = { train = "Speed", visit = "Sleep", upgrade = "Upgrades" }
table.freeze(TASK_ICONS)

-- What the button says and what a press does. Two with the same `key` are the same thing to the player.
type Face = {
	read key: string,
	read text: string,
	read theme: string,
	read icon: string,
	read calls: boolean,
	read isWaiting: boolean,
	read counts: Goal.GoalView?,
	read press: () -> (),
}

type View = {
	read root: Frame,
	read button: Button.Handle,
	read bar: ProgressBar.Handle,
	read pop: UIScale,
	read popIn: Tween,
	read pulsing: UIScale,
	stopPulse: (() -> ())?,
	face: Face?,
}

local GoalLine = {}

-- Runs `lead`, unless the player is on the treadmill: from there nobody follows an arrow.
local function guide(ctx: ClientContext, place: Goal.Place, lead: () -> ())
	if ctx.ProgressControls.training() == nil then
		lead()
	elseif place ~= "Treadmill" then
		Toast.show(Refusal.text("Progress", "training"), "bad")
	end
end

-- What the line says of the goal of `view`, and its icon.
local function wordsOf(view: Goal.GoalView): (string, string)
	local goal, giant = view.goal, view.giant
	local text = if giant then TEXTS.Visit[giant] else TEXTS.List[goal.Id]
	local own = if IS_PLACE[goal.Kind] then goal.Biome else nil
	return text, own or TASK_ICONS[goal.Task or ""] or ICONS[goal.Kind]
end

-- The face of a goal that is not met yet.
local function goalFace(ctx: ClientContext, view: Goal.GoalView): Face
	local goal = view.goal
	local text, icon = wordsOf(view)
	return {
		key = goal.Id,
		text = text,
		theme = "blue",
		icon = icon,
		calls = false,
		isWaiting = false,
		counts = if view.need > 1 and not AT_ONCE[goal.Kind] then view else nil,
		press = function()
			if goal.Kind == "help" then
				-- The mark over that player leads there: an arrow would be a second guide.
				Toast.show(TEXTS.HelpHow, "good")
				return
			elseif goal.Kind == "drink" and ctx.ProgressControls.training() == nil then
				-- On a phone its button comes only with the training.
				Toast.show(TEXTS.DrinkHow, "good")
			end
			guide(ctx, goal.Place, ctx.GoalControls.lead)
		end,
	}
end

-- What the line says now, whatever covers it; nil when there is nothing to do next.
local function faceOf(ctx: ClientContext): Face?
	local goals = ctx.GoalControls
	local view = goals.view()
	if view and view.isMet then
		local isWaiting = goals.isClaiming()
		return {
			key = `claim{view.number}{isWaiting}`,
			text = if isWaiting
				then TEXTS.Waiting
				else string.format(TEXTS.Claim, Format.short(view.reward)),
			theme = "green",
			icon = "Coin",
			calls = not isWaiting,
			isWaiting = isWaiting,
			counts = nil,
			press = goals.claim,
		}
	elseif goals.rebirthProgress() == 1 then
		return {
			key = "rebirth",
			text = TEXTS.CanRebirth,
			theme = "orange",
			icon = "Rebirth",
			calls = true,
			isWaiting = false,
			counts = nil,
			press = function()
				guide(ctx, "Rebirth", goals.leadToRebirth)
			end,
		}
	end
	return if view then goalFace(ctx, view) else nil
end

-- Whether `face` serves the player now: who trains can only follow what is done there, but is told what they
-- got.
local function serves(ctx: ClientContext, face: Face): boolean
	local view = ctx.GoalControls.view()
	return ctx.ProgressControls.training() == nil
		or face.calls
		or face.isWaiting
		or (view ~= nil and view.goal.Place == "Treadmill")
end

-- Draws `face` on `view`: another thing to do pops in; the same one only counts.
local function draw(view: View, face: Face)
	local before = view.face
	view.face = face
	if before == nil or before.key ~= face.key then
		view.button.setTheme(face.theme)
		view.button.setIcon(face.icon)
		view.button.setWaiting(face.isWaiting)
		view.pop.Scale = TIMING.Toast.InScale
		view.popIn:Play()
	end
	if before == nil or before.text ~= face.text then
		view.button.setText(face.text)
	end
	Pulse.toggle(view, view.pulsing, face.calls)
	local counts = face.counts
	view.bar.instance.Visible = counts ~= nil
	if counts then
		view.bar.setValue(counts.have / counts.need)
		view.bar.setText(string.format(TEXTS.Progress, Format.progress(counts.have, counts.need)))
	end
end

-- A frame that covers `parent` and grows from its middle, and its scale.
local function scaler(parent: Frame, name: string): (Frame, UIScale)
	local frame = Layers.frame(name, parent)
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromScale(1, 1)
	local scale = Instance.new("UIScale")
	scale.Name = "Scale"
	scale.Parent = frame
	return frame, scale
end

-- The bar over the lower edge of the button.
local function buildBar(body: Frame, trove: Packages.Trove): ProgressBar.Handle
	local bar = ProgressBar.new(body, { tone = "calm" })
	Layers.own(trove, bar)
	bar.instance.Name = "GoalBar"
	bar.instance.AnchorPoint = Vector2.new(0.5, 1)
	bar.instance.Position = UDim2.fromScale(0.5, 1)
	bar.instance.Size = UDim2.new(PLACE.Share, 0, 0, PLACE.Bar)
	bar.instance.ZIndex = Layers.Z.Sticker
	return bar
end

-- Gives the button, in `holder`, the width of `root` or, where the buttons at the left leave less than it wants, as
-- wide as that at the top of the pulse.
local function fit(root: Frame, holder: Frame)
	local isTight = root.Size.X.Offset < PLACE.Size.X
	local share = if isTight then 1 / (1 + TIMING.Pulse.Scale) else 1
	holder.Size = UDim2.fromScale(share, 1)
end

local function build(parent: Instance, trove: Packages.Trove): View
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	root.Visible = false
	-- Three things scale: the pulse, the pop and, on its own, the button under a finger.
	local holder, pulsing = scaler(root, "Holder")
	local body, pop = scaler(holder, "Body")
	local press: () -> ()
	local button = Button.new(body, {
		text = "",
		theme = "blue",
		style = "Small",
		icon = "Paw",
		onActivated = function()
			press()
		end,
	})
	Layers.own(trove, button)
	button.instance.Name = "GoalButton"
	button.instance.Size = UDim2.new(1, 0, 0, PLACE.Button)
	local view: View = {
		root = root,
		button = button,
		bar = buildBar(body, trove),
		pop = pop,
		popIn = trove:Add(TweenService:Create(pop, TIMING.ToastIn, { Scale = 1 })),
		pulsing = pulsing,
		stopPulse = nil,
		face = nil,
	}
	press = function()
		local face = view.face
		if face then
			face.press()
		end
	end
	trove:Add(function()
		Pulse.toggle(view, pulsing, false)
	end)
	trove:Connect(root:GetPropertyChangedSignal("Size"), function()
		fit(root, holder)
	end)
	root.Parent = parent
	return view
end

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function GoalLine.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local view = build(parent, trove)
	local voice: Speech.Voice
	local function look()
		local isFree = #ctx.TripControls.cargo() == 0 and voice.may()
		local face = if isFree then faceOf(ctx) else nil
		if face and not serves(ctx, face) then
			face = nil
		end
		view.root.Visible = face ~= nil
		if face then
			draw(view, face)
		end
	end
	voice = Speech.join(parent, ctx, "Goal", trove, look)
	HudLayout.followSpeech(view.root, parent, ctx, PLACE.Size, trove)
	trove:Connect(ctx.GoalControls.Changed, look)
	trove:Connect(ctx.TripControls.CargoChanged, look)
	trove:Connect(ctx.ProgressControls.TrainingChanged, look)
	trove:Connect(ctx.GoalControls.Refused, function(code: string)
		Toast.show(Refusal.text("Goals", code), "bad")
	end)
	look()
	return table.freeze({
		instance = view.root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return GoalLine
