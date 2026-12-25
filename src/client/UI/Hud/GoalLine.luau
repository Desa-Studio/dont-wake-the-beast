--!strict
-- GoalLine: what the player should do next once the tutorial is over (specs 006 and 009), where the tutorial spoke:
-- one goal, with a bar of how far they are. A press leads there with the arrow. A goal that is met turns
-- green and a press pays it; with nothing to claim, who can rebirth reads that instead. It goes away with a
-- beast in the arms and, for who trains, when it is done elsewhere: Hud/TrainingGoal says then what for. It is
-- the last of those who speak at the top center (Hud/Speech). Out in a biome with a phone it folds to a tile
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

-- Whether a face goes on the tile of `layer` now: out in a biome with a phone, with nothing to claim and once
-- the player has had it whole for a while.
local function folder(ctx: ClientContext, layer: Instance): (face: Face?) -> boolean
	local clock = ctx.deps.clock or os.clock
	-- What the player should do, and until when that is new. What was there as the game began is not.
	local key: string?, newUntil = nil, 0
	return function(face: Face?): boolean
		if face and face.key ~= key then
			newUntil = if key then clock() + PLACE.NewSeconds else 0
			key = face.key
		end
		return Moment.isOut(ctx, layer)
			and clock() >= newUntil
			and not (face ~= nil and (face.calls or face.isWaiting))
	end
end

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function GoalLine.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local view = build(parent, trove)
	local tile = GoalTile.new(parent, trove)
	local folds, isFolded = folder(ctx, parent), false
	local voice: Speech.Voice
	local function look()
		local face = if #ctx.TripControls.cargo() == 0 then GoalFace.of(ctx) else nil
		if face and not GoalFace.serves(ctx, face) then
			face = nil
		end
		isFolded = folds(face)
		-- Who calms a giant has one thing to do.
		tile.set(if isFolded and not voice.wants("Giant") then face else nil)
		local whole = if not isFolded and voice.may() then face else nil
		view.root.Visible = whole ~= nil
		if whole then
			draw(view, whole)
		end
	end
	voice = Speech.join(parent, ctx, "Goal", trove, look)
	HudLayout.followSpeech(view.root, parent, ctx, PLACE.Size, trove)
	trove:Connect(ctx.GoalControls.Changed, look)
	trove:Connect(ctx.TripControls.CargoChanged, look)
	-- Where the player stands and how new it is change without an event.
	Moment.follow(ctx, trove, function()
		if folds(GoalFace.of(ctx)) ~= isFolded then
			look()
		end
	end)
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
