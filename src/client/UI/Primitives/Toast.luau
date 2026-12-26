--!strict
-- Toast: short messages that drop in at the top of the screen, one at a time, and leave on their own. A
-- message that comes while another shows waits for its turn, and the one that shows leaves sooner. One that
-- already shows pops again and its time starts over, and one that already waits, waits once. While something
-- else has the word none shows.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Theme = require(script.Parent.Parent.Theme)
local Layers = require(script.Parent.Layers)

local COLORS = Theme.Colors
local TOAST = Theme.Sizes.Toast
local PANEL = Theme.Sizes.ToastPanel
local TIMING = Theme.Motion

-- `bad` says why a press failed and `tip` how it is done: both answer it, and are worth nothing later.
export type Tone = "info" | "good" | "bad" | "tip"

export type Props = {
	-- How long a message stays with no other waiting; the time of Theme.Motion when absent.
	read seconds: number?,
}

export type Handle = {
	-- Covers its parent and takes no input; the message goes at its top.
	read instance: Frame,
	-- `isWhole` has it stay all its time, whoever waits, and keep its turn, however many do and however long.
	read show: (text: string, tone: Tone, isWhole: boolean?) -> (),
	-- Where the message goes among what shares the top with it: how wide it is, how far from the top and
	-- how far left of the middle, 0 when absent.
	read setPlace: (width: number, top: number, shift: number?) -> (),
	-- Has it say nothing until it is let go.
	read hold: (isHeld: boolean) -> (),
	read destroy: () -> (),
}

-- `at` is when it came.
type Message = { read text: string, read tone: Tone, read isWhole: boolean?, read at: number }

-- The toast on screen and what moves it.
type Row = {
	frame: Frame,
	fill: UIGradient,
	text: Layers.Text,
	scale: UIScale,
	enter: Tween,
	leave: Tween,
}

-- What a stack says: the message on screen, since when, those that wait and what will take it away.
type State = {
	current: Message?,
	since: number,
	waiting: { Message },
	timer: thread?,
	isLeaving: boolean,
	isDestroyed: boolean,
}

local Toast = {}

-- Every stack alive, oldest first: `Toast.show` speaks through the last one.
local stacks: { Handle } = {}
-- How many toasts show, and what is called when one comes or goes.
local showing = 0
local followers: { [{}]: () -> () } = {}
-- Whether something else has the word now.
local isHeld = false

-- Counts `change` more toasts on screen and tells the followers.
local function count(change: number)
	showing += change
	for _, look in table.clone(followers) do
		look()
	end
end

local function buildRow(stack: Frame, trove: Packages.Trove): Row
	local frame = Layers.frame("Toast", nil)
	frame.AnchorPoint = Vector2.new(0.5, 0)
	frame.Position = UDim2.new(0.5, 0, 0, TOAST.Top)
	frame.Size = UDim2.fromOffset(TOAST.Size.X, TOAST.Size.Y)
	frame.Visible = false
	Layers.corner(frame, PANEL.Corner)
	Layers.stroke(frame, COLORS.StrokeDark, PANEL.Stroke)
	local fill = Layers.paint(frame, COLORS.Toasts.info)
	Layers.studs(frame, false)
	Layers.line(frame, PANEL.Stroke, COLORS.White, PANEL.LineFade)
	local text = Layers.text(frame, {
		name = "Text",
		text = "",
		font = Theme.Fonts.Heavy,
		size = Theme.Sizes.Text.body.Size,
		stroke = Theme.Sizes.Text.body.Stroke,
		tint = COLORS.StrokeDark,
		extruded = true,
	})
	text.box.AnchorPoint = Vector2.new(0.5, 0.5)
	text.box.Position = UDim2.fromScale(0.5, 0.5)
	text.box.Size = UDim2.new(1, -2 * PANEL.Padding, 1, -2 * PANEL.Rise)
	local scale = Instance.new("UIScale")
	scale.Name = "Scale"
	scale.Parent = frame
	frame.Parent = stack
	local out = { Scale = TIMING.Toast.OutScale }
	return {
		frame = frame,
		fill = fill,
		text = text,
		scale = scale,
		enter = trove:Add(TweenService:Create(scale, TIMING.ToastIn, { Scale = 1 })),
		leave = trove:Add(TweenService:Create(scale, TIMING.ToastOut, out)),
	}
end

local function isSame(one: Message?, other: Message): boolean
	return one ~= nil and one.text == other.text and one.tone == other.tone
end

local function stopTimer(state: State)
	if state.timer then
		task.cancel(state.timer)
		state.timer = nil
	end
end

-- Takes the toast off the screen.
local function hide(state: State, row: Row)
	state.current, state.isLeaving = nil, false
	if row.frame.Visible then
		row.frame.Visible = false
		count(-1)
	end
end

-- Says the next message that waits, or nothing more.
local advance: (state: State, row: Row, seconds: number) -> ()

-- Has the message on screen leave once it was there for `seconds`, or sooner if others wait. The clock
-- says when it is gone and not the end of the tween, which may never come.
local function schedule(state: State, row: Row, seconds: number)
	stopTimer(state)
	local isWhole = state.current ~= nil and state.current.isWhole == true
	local isHurried = #state.waiting > 0 and not isWhole
	local stay = if isHurried then math.min(seconds, TIMING.Toast.Hurried) else seconds
	state.timer = task.delay(math.max(0, state.since + stay - os.clock()), function()
		state.isLeaving = true
		row.leave:Play()
		state.timer = task.delay(TIMING.ToastOut.Time, function()
			state.timer = nil
			advance(state, row, seconds)
		end)
	end)
end

-- Drops `message` in.
local function enter(state: State, row: Row, message: Message, seconds: number)
	local appears = not row.frame.Visible
	state.current, state.since, state.isLeaving = message, os.clock(), false
	row.leave:Cancel()
	row.fill.Color = COLORS.Toasts[message.tone]
	Layers.write(row.text, message.text)
	row.frame.Visible = true
	row.scale.Scale = TIMING.Toast.InScale
	row.enter:Play()
	schedule(state, row, seconds)
	if appears then
		count(1)
	end
end

advance = function(state: State, row: Row, seconds: number)
	local message = table.remove(state.waiting, 1)
	if message then
		enter(state, row, message, seconds)
	else
		hide(state, row)
	end
end

-- Takes out of `waiting` the oldest message but those that are whole; the oldest of all when all of them are.
local function forgetOldest(waiting: { Message })
	for index, message in waiting do
		if not message.isWhole then
			table.remove(waiting, index)
			return
		end
	end
	table.remove(waiting, 1)
end

-- Whether `message` answers a press.
local function isAnswer(message: Message): boolean
	return (message.tone == "bad" or message.tone == "tip") and not message.isWhole
end

-- Takes out of `waiting` what answers a press, `seconds` ago or more: it answers nothing by then.
local function forgetFailed(waiting: { Message }, seconds: number)
	for index = #waiting, 1, -1 do
		local message = waiting[index]
		if isAnswer(message) and os.clock() - message.at >= seconds then
			table.remove(waiting, index)
		end
	end
end

-- Says `message` now, if nothing else is on screen, or puts it at the end of those that wait. When there
-- are too many the oldest of them is not said: it is old news by then.
local function receive(state: State, row: Row, message: Message, seconds: number)
	if state.isDestroyed then
		return
	elseif not isHeld and (state.current == nil or isSame(state.current, message)) then
		enter(state, row, message, seconds)
		return
	elseif isHeld and isAnswer(message) then
		-- Of the presses that fail meanwhile only the last is told: they take no turn from the news.
		forgetFailed(state.waiting, 0)
	end
	for _, other in state.waiting do
		if isSame(other, message) then
			return
		end
	end
	table.insert(state.waiting, message)
	if #state.waiting > TOAST.Waiting then
		forgetOldest(state.waiting)
	end
	if state.current and not state.isLeaving then
		schedule(state, row, seconds)
	end
end

-- Takes the message on screen away at once. One that there was no time to read is the next to be said.
local function cut(state: State, row: Row)
	local message = state.current
	local isNew = os.clock() - state.since < TIMING.Toast.Hurried
	if message and not state.isLeaving and (message.isWhole or isNew) then
		table.insert(state.waiting, 1, message)
	end
	stopTimer(state)
	row.leave:Cancel()
	hide(state, row)
end

-- Says what waited while something else had the word, but why a press failed long ago.
local function resume(state: State, row: Row, seconds: number)
	forgetFailed(state.waiting, TIMING.Toast.Hurried)
	advance(state, row, seconds)
end

-- Takes a stack out of those `Toast.show` may speak through.
local function forget(handle: Handle)
	local index = table.find(stacks, handle)
	if index then
		table.remove(stacks, index)
	end
end

-- Creates the place of the toasts under `parent` and returns its handle. `Toast.show` uses the one
-- created last.
function Toast.new(parent: Instance, props: Props): Handle
	local trove = Trove.new()
	local stack: Frame = trove:Add(Layers.frame("Toasts", nil))
	stack.ZIndex = TOAST.ZIndex
	local seconds = props.seconds or TIMING.Toast.Seconds
	local row = buildRow(stack, trove)
	local state: State = {
		current = nil,
		since = 0,
		waiting = {},
		timer = nil,
		isLeaving = false,
		isDestroyed = false,
	}
	local handle: Handle
	handle = table.freeze({
		instance = stack,
		show = function(text: string, tone: Tone, isWhole: boolean?)
			local message = { text = text, tone = tone, isWhole = isWhole, at = os.clock() }
			receive(state, row, message, seconds)
		end,
		hold = function(isHeldNow: boolean)
			if isHeldNow then
				cut(state, row)
			else
				resume(state, row, seconds)
			end
		end,
		setPlace = function(width: number, top: number, shift: number?)
			row.frame.Size = UDim2.fromOffset(width, TOAST.Size.Y)
			row.frame.Position = UDim2.new(0.5, -(shift or 0), 0, top)
		end,
		destroy = function()
			state.isDestroyed = true
			stopTimer(state)
			hide(state, row)
			forget(handle)
			trove:Destroy()
		end,
	})
	stack.Parent = parent
	table.insert(stacks, handle)
	return handle
end

-- Shows a message on the stack created last, all its time when `isWhole`. Without a stack there is nowhere to
-- show it.
function Toast.show(text: string, tone: Tone, isWhole: boolean?)
	local stack = stacks[#stacks]
	if stack then
		stack.show(text, tone, isWhole)
	end
end

-- Has no toast show while `held`, as something else has the word. The news that came meanwhile is said after it;
-- why a press failed, only if it was a moment ago.
function Toast.hold(held: boolean)
	if held == isHeld then
		return
	end
	isHeld = held
	for _, stack in table.clone(stacks) do
		stack.hold(held)
	end
end

-- Whether a toast is on screen.
function Toast.isShowing(): boolean
	return showing > 0
end

-- Calls `look` when a toast comes to an empty place or leaves it empty, until `trove` is cleaned.
function Toast.follow(trove: Packages.Trove, look: () -> ())
	local key = {}
	followers[key] = look
	trove:Add(function()
		followers[key] = nil
	end)
end

return Toast
