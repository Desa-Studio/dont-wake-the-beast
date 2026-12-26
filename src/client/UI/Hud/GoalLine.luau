--!strict
-- GoalLine: what the player should do next once the tutorial is over (specs 006 and 009), where the tutorial spoke:
-- one goal, with a bar of how far they are. A press leads there with the arrow. A goal that is met turns
-- green, its bar says what it gives and a press pays it; with nothing to claim, who can rebirth reads that
-- instead. It goes away with a beast in the arms. It is the last of those who speak at the top center (Hud/Speech). On a phone, out in a biome or training on (Hud/Moment.folds), it folds to a tile
-- beside the menu (Hud/GoalTile), while there is nothing to claim: the middle of so low a screen is the horizon,
-- where the beasts are.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Button = require(script.Parent.Parent.Primitives.Button)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local ProgressBar = require(script.Parent.Parent.Primitives.ProgressBar)
local Toast = require(script.Parent.Parent.Primitives.Toast)
local Refusal = require(script.Parent.Parent.Refusal)
local Theme = require(script.Parent.Parent.Theme)
local GoalFace = require(script.Parent.GoalFace)
local GoalTile = require(script.Parent.GoalTile)
local HudLayout = require(script.Parent.HudLayout)
local Moment = require(script.Parent.Moment)
local Speech = require(script.Parent.Speech)

type ClientContext = ClientContext.ClientContext
type Face = GoalFace.Face

local NAME = "GoalLine"
local TEXTS = Copy.Goals
local PLACE = Theme.Hud.Goal
local TIMING = Theme.Motion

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
	Pulse.toggle(view, view.pulsing, face.calls or face.beckons, Pulse.Turns.Goal)
	local counts, gives = face.counts, face.gives
	view.bar.instance.Visible = counts ~= nil or gives ~= nil
	-- What it gives shines as the bar of a rebirth that is ready does.
	view.bar.setTone(if gives and face.calls then "warn" else "calm")
	if gives then
		view.bar.setValue(1)
		view.bar.setText(gives)
	elseif counts then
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

-- When each thing that the line said in this visit is no longer new, by its key; one that never showed has none.
type News = { [string]: number }

-- Has `view` or its tile say what serves the player on `layer`; returns what looks at it again.
local function teller(
	view: View,
	layer: Instance,
	ctx: ClientContext,
	trove: Packages.Trove,
	voiceOf: () -> Speech.Voice
): () -> ()
	local clock = ctx.deps.clock or os.clock
	local tile = GoalTile.new(layer, trove)
	local news: News = {}
	-- Whether it folded the last time, and when what shows whole there does.
	local wasFolding, foldsAt = false, math.huge
	local function look()
		-- Who still has a golden beast to bring reads of nothing else.
		local isLearning = ctx.TutorialView.view() ~= nil
		local face, voice = if isLearning then nil else GoalFace.now(ctx), voiceOf()
		if face and next(news) == nil then
			-- What was there as the game began is not new.
			news[face.key] = 0
		end
		local isFolding = Moment.folds(ctx, layer)
		local readBy = if face then news[face.key] else nil
		-- Who trains on was called for longer than that, or knew it.
		local isRead = ctx.ProgressControls.training() ~= nil
			or (readBy ~= nil and clock() >= readBy)
		local folded = if isFolding and isRead and face and not face.pays then face else nil
		-- Who calms a giant has one thing to do.
		local small = if voice.wants("Giant") then nil else folded
		tile.set(small)
		local whole = if folded == nil and voice.may() then face else nil
		view.root.Visible = whole ~= nil
		if whole then
			draw(view, whole)
			readBy = readBy or clock() + PLACE.NewSeconds
			news[whole.key] = readBy
		end
		-- Folded it was read already, and who goes on without it is not kept waiting.
		local said = if small and voice.may() then small else whole
		ctx.GoalControls.noteShown(if said then said.key else nil)
		wasFolding = isFolding
		foldsAt = if isFolding and whole and not whole.pays then readBy or math.huge else math.huge
	end
	-- Where the player stands and how new it is change without an event.
	Moment.follow(ctx, trove, function()
		if Moment.folds(ctx, layer) ~= wasFolding or clock() >= foldsAt then
			look()
		end
	end)
	return look
end

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function GoalLine.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local view = build(parent, trove)
	local voice: Speech.Voice
	local look = teller(view, parent, ctx, trove, function(): Speech.Voice
		return voice
	end)
	voice = Speech.join(parent, ctx, "Goal", trove, look)
	HudLayout.followSpeech(view.root, parent, ctx, PLACE.Size, trove)
	trove:Connect(ctx.GoalControls.Changed, look)
	trove:Connect(ctx.TripControls.CargoChanged, look)
	trove:Connect(ctx.EconomyControls.FullPenChanged, look)
	trove:Connect(ctx.ProgressControls.TrainingChanged, look)
	HudLayout.follow(parent, trove, function()
		look()
	end)
	trove:Connect(ctx.GoalControls.Refused, function(code: string)
		Toast.show(Refusal.text("Goals", code), "bad")
	end)
	return table.freeze({
		instance = view.root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return GoalLine
