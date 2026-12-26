--!strict
-- TutorialHint: what the step of the tutorial in course asks for, in one sentence of six words at most
-- (decision D90, spec 005). It goes at the top center of the HUD, large and without a panel, under the
-- Sleep bars and the row of the cart, and names the key of the device in use. While it lasts,
-- what happens in the world is silent there (Hud/Speech).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Config = require(ReplicatedStorage.Shared.Config.Tutorial)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local TutorialRules = require(ReplicatedStorage.Shared.Rules.TutorialRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Tutorial = require(ReplicatedStorage.Shared.Types.Tutorial)
local OwnPlot = require(script.Parent.Parent.OwnPlot)
local BigText = require(script.Parent.Parent.Primitives.BigText)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Toast = require(script.Parent.Parent.Primitives.Toast)
local Theme = require(script.Parent.Parent.Theme)
local HudLayout = require(script.Parent.HudLayout)
local Speech = require(script.Parent.Speech)

type ClientContext = ClientContext.ClientContext

local NAME = "TutorialHint"
local TEXTS = Copy.Hud
local SPEECH = Theme.Hud.Speech
-- What the player reads. Where the text has a "%s" goes how the player asks for `action`: its key or, on
-- touch, its button, which has the action's name; or the Speed that is left.
type Line = { read text: string, read action: ClientContext.GameAction? }

local function lineOf(goal: Tutorial.Goal, action: ClientContext.GameAction?): Line
	return table.freeze({ text = TEXTS.Tutorial[goal], action = action })
end

local LINES: { [Tutorial.Goal]: Line } = {
	capture = lineOf("capture", "Capture"),
	deliver = lineOf("deliver"),
	collect = lineOf("collect"),
	train = lineOf("train"),
	uncommon = lineOf("uncommon"),
	rare = lineOf("rare"),
	bring = lineOf("bring", "Calm"),
	upgrade = lineOf("upgrade"),
	golden = lineOf("golden"),
}
table.freeze(LINES)
-- Instead of `rare`, for a player with no Calm left: without it the next one is hard to bring home. And of
-- `bring`, for who spent them on the way.
local REFILL: Line = table.freeze({ text = TEXTS.Refill })
-- Instead of `capture`, for who is farther than Config/Tutorial.FarStuds from the beast: from their plot they see
-- none, and the key does nothing there. On touch, until the button is there: nobody is sent to one they do not see.
local FOLLOW: Line = table.freeze({ text = TEXTS.Follow })
-- Instead of `capture`, for who presses it with a finger: the button has its own name on it.
local TOUCH: Line = table.freeze({ text = TEXTS.CaptureTouch })
-- And for them while that button does not show and no beast is there to be led to.
local FIND: Line = table.freeze({ text = TEXTS.Find })
-- Instead of any, for one on the treadmill: how much is left, and then how to get off it.
local TRAINING: Line = table.freeze({ text = TEXTS.Training })
local TRAINED: Line = table.freeze({ text = TEXTS.Trained })

-- What the screen remembers between changes.
type View = {
	text: BigText.Handle,
	voice: Speech.Voice,
	line: Line?,
	-- What it says now, which changes with the Speed that is left.
	said: string,
	-- Whether a step was ever shown: only who did the tutorial hears that it ended.
	started: boolean,
}

local TutorialHint = {}

-- How much Speed the player lacks to be as fast as the tutorial asks; 0 or less once they are.
local function speedLeft(ctx: ClientContext): number
	local serverTime = ctx.deps.serverTime
	local speed = ctx.ProgressControls.speedAt(if serverTime then serverTime() else 0)
	return math.ceil(TutorialRules.trainSpeed() - speed)
end

-- What the player reads of `line` on the device in use.
local function textOf(ctx: ClientContext, line: Line): string
	if line == TRAINING then
		-- At least 1 until the server says the step is done.
		return string.format(line.text, Format.thousands(math.max(speedLeft(ctx), 1)))
	end
	if line.action == nil then
		return line.text
	end
	local hint = ctx.Input.hintFor(line.action)
	return string.format(line.text, if hint and hint.text then hint.text else line.action)
end

-- Says `line`, popping in when it is another one, or nothing.
local function show(view: View, ctx: ClientContext, line: Line?)
	if line == nil then
		if view.line then
			view.line = nil
			view.text.say(nil)
		end
		return
	end
	local said = textOf(ctx, line)
	if line ~= view.line then
		view.text.say(said)
	elseif said ~= view.said then
		view.text.update(said)
	end
	view.line, view.said = line, said
end

-- Whether the player, with nothing in their arms, still has a way to go to where `step` sends them, as who has not
-- come into the world yet. A beast they have just caught comes a moment before the next step.
local function isFar(ctx: ClientContext, step: Tutorial.TutorialView): boolean
	local at, here = step.at, OwnPlot.standing(ctx)
	return at ~= nil
		and #ctx.TripControls.cargo() == 0
		and not ctx.Carry.canCapture()
		and (
			here == nil
			or ctx.Input.device() == "Touch"
			or Vector2.new(at.x - here.x, at.z - here.z).Magnitude > Config.FarStuds
		)
end

-- What the hint says to who has a beast to capture. A finger is told of its button only while that shows.
local function captureLine(ctx: ClientContext, step: Tutorial.TutorialView): Line
	if isFar(ctx, step) then
		return FOLLOW
	elseif ctx.Input.device() ~= "Touch" then
		return LINES.capture
	end
	local isAtIt = ctx.Carry.canCapture() or #ctx.TripControls.cargo() > 0
	return if isAtIt then TOUCH else FIND
end

-- Whether the server said that the player has no Calm left.
local function isOutOfCalm(ctx: ClientContext): boolean
	return ctx.ClientState.get("calmCharges") == 0
end

-- What the hint says for `step`, whatever covers it.
local function lineFor(ctx: ClientContext, step: Tutorial.TutorialView): Line
	local training = ctx.ProgressControls.training() ~= nil
	if training and step.goal == "train" then
		return TRAINING
	elseif training and speedLeft(ctx) <= 0 then
		return TRAINED
	elseif ctx.TutorialView.isRefilling() or (step.goal == "bring" and isOutOfCalm(ctx)) then
		return REFILL
	elseif step.goal == "capture" then
		return captureLine(ctx, step)
	end
	return LINES[step.goal]
end

-- Writes the hint for the step in course.
local function refresh(view: View, ctx: ClientContext)
	local step = ctx.TutorialView.view()
	if step then
		view.started = true
	elseif view.started then
		view.started = false
		Toast.show(TEXTS.Goodbye, "good")
	end
	show(view, ctx, if step and view.voice.may() then lineFor(ctx, step) else nil)
end

-- Calls `update` a few times per second while there is a step: the Speed on the treadmill and the chat
-- change without an event.
local function followTime(ctx: ClientContext, trove: Packages.Trove, update: () -> ())
	local clock, frame = ctx.deps.clock, ctx.deps.frame
	if clock and frame then
		local lastLook = clock()
		trove:Connect(frame, function()
			debug.profilebegin(NAME)
			if clock() - lastLook >= Theme.Progress.CheckSeconds and ctx.TutorialView.view() then
				lastLook = clock()
				update()
			end
			debug.profileend()
		end)
	end
end

-- Builds the screen under `parent`, the root of the HUD layer, and returns its handle.
function TutorialHint.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local text = BigText.new(parent, {
		name = NAME,
		size = SPEECH.Text,
		stroke = SPEECH.Stroke,
		fill = SPEECH.Fill,
		tint = SPEECH.Outline,
	})
	Layers.own(trove, text)
	local view: View
	local function update()
		refresh(view, ctx)
	end
	local voice = Speech.join(parent, ctx, "Tutorial", trove, update)
	local fresh: View = { text = text, voice = voice, line = nil, said = "", started = false }
	view = fresh
	HudLayout.followSpeech(text.instance, parent, ctx, SPEECH.Size, trove, text.grow)
	trove:Connect(ctx.TutorialView.Changed, update)
	trove:Connect(ctx.TutorialView.Lost, function(isTaken: boolean)
		Toast.show(if isTaken then TEXTS.Taken else TEXTS.Gone, "bad")
	end)
	trove:Connect(ctx.Input.DeviceChanged, function()
		-- The same line reads another way, and pops to say so.
		view.line = nil
		update()
	end)
	trove:Connect(ctx.ProgressControls.TrainingChanged, update)
	followTime(ctx, trove, update)
	update()
	return table.freeze({
		instance = text.instance,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return TutorialHint
