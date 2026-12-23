--!strict
-- Toast: short messages that drop in at the top of the screen and leave on their own. A stack
-- is built once with all its rows; a message takes a free row, or the oldest one. One that already
-- shows pops again and stays its whole time from then on, instead of piling up.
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

export type Tone = "info" | "good" | "bad"

export type Props = {
	-- How long a message stays; the time of Theme.Motion when absent.
	read seconds: number?,
}

export type Handle = {
	-- Covers its parent and takes no input; the messages pile up at its top.
	read instance: Frame,
	read show: (text: string, tone: Tone) -> (),
	-- Where the messages go among what shares the top with them: how wide they are, how far from the
	-- top the first one goes, how many show at once, up to the rows of the stack, and how far left of
	-- the middle, 0 when absent. The oldest that no longer fit leave at once.
	read setPlace: (width: number, top: number, count: number, shift: number?) -> (),
	read destroy: () -> (),
}

type Row = {
	frame: Frame,
	fill: UIGradient,
	text: Layers.Text,
	scale: UIScale,
	enter: Tween,
	leave: Tween,
	-- 0 while the row is free; otherwise the turn in which its message was shown.
	turn: number,
	-- What it says while it is taken, the tone first.
	message: string,
	timer: thread?,
}

local Toast = {}

-- Every stack alive, oldest first: `Toast.show` speaks through the last one.
local stacks: { Handle } = {}

local function buildRow(stack: Frame, trove: Packages.Trove): Row
	local frame = Layers.frame("Toast", nil)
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
	return {
		frame = frame,
		fill = fill,
		text = text,
		scale = scale,
		enter = trove:Add(TweenService:Create(scale, TIMING.ToastIn, { Scale = 1 })),
		leave = trove:Add(
			TweenService:Create(scale, TIMING.ToastOut, { Scale = TIMING.Toast.OutScale })
		),
		turn = 0,
		message = "",
	}
end

local function buildStack(): (Frame, UIPadding)
	local stack = Layers.frame("Toasts", nil)
	stack.ZIndex = TOAST.ZIndex
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Vertical
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Padding = UDim.new(0, TOAST.Gap)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = stack
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, TOAST.Top)
	padding.Parent = stack
	return stack, padding
end

-- Every row of a stack, built once. A row hides itself when it has finished leaving.
local function buildRows(stack: Frame, trove: Packages.Trove): { Row }
	local rows: { Row } = {}
	for index = 1, TOAST.Rows do
		local row = buildRow(stack, trove)
		rows[index] = row
		trove:Connect(row.leave.Completed, function(playback: Enum.PlaybackState)
			-- A row that got a new message while it was leaving stays.
			if playback == Enum.PlaybackState.Completed and row.timer == nil then
				row.frame.Visible = false
				row.turn = 0
			end
		end)
	end
	return rows
end

-- The row that has shown its message the longest and how many show one; no row while none does.
local function oldest(rows: { Row }): (Row?, number)
	local chosen: Row?, showing = nil, 0
	for _, row in rows do
		if row.turn > 0 then
			showing += 1
			if chosen == nil or row.turn < chosen.turn then
				chosen = row
			end
		end
	end
	return chosen, showing
end

-- The row a new message takes where `count` show at once: the one that already says it, a free one or
-- the oldest.
local function pick(rows: { Row }, count: number, message: string): Row
	for _, row in rows do
		-- One that is leaving has no timer: it counts as gone.
		if row.turn > 0 and row.timer and row.message == message then
			return row
		end
	end
	local old, showing = oldest(rows)
	if old and showing >= count then
		return old
	end
	for _, row in rows do
		if row.turn == 0 then
			return row
		end
	end
	return old or rows[1]
end

local function dismiss(row: Row)
	if row.timer then
		task.cancel(row.timer)
		row.timer = nil
	end
end

local function resize(rows: { Row }, width: number)
	for _, row in rows do
		row.frame.Size = UDim2.fromOffset(width, TOAST.Size.Y)
	end
end

-- Takes the oldest messages away until no more than `count` show.
local function trim(rows: { Row }, count: number)
	local old, showing = oldest(rows)
	while old and showing > count do
		dismiss(old)
		old.leave:Cancel()
		old.frame.Visible = false
		old.turn = 0
		old, showing = oldest(rows)
	end
end

-- Writes the message number `turn` on `row` and drops it in.
local function enter(row: Row, turn: number, text: string, tone: Tone)
	row.turn = turn
	row.message = tone .. text
	row.fill.Color = COLORS.Toasts[tone]
	Layers.write(row.text, text)
	row.frame.LayoutOrder = turn
	row.frame.Visible = true
	row.scale.Scale = TIMING.Toast.InScale
	row.enter:Play()
end

-- Takes a stack out of those `Toast.show` may speak through.
local function forget(handle: Handle)
	local index = table.find(stacks, handle)
	if index then
		table.remove(stacks, index)
	end
end

-- Creates a stack of toasts under `parent` and returns its handle. `Toast.show` uses the stack
-- created last.
function Toast.new(parent: Instance, props: Props): Handle
	local trove = Trove.new()
	local stack, padding = buildStack()
	trove:Add(stack)
	local seconds = props.seconds or TIMING.Toast.Seconds
	local rows = buildRows(stack, trove)
	local turn, limit = 0, TOAST.Rows
	-- A handle kept after `destroy` must not schedule a timer nobody will cancel.
	local destroyed = false

	local function show(text: string, tone: Tone)
		if destroyed then
			return
		end
		local row = pick(rows, limit, tone .. text)
		dismiss(row)
		turn += 1
		enter(row, turn, text, tone)
		row.timer = task.delay(seconds, function()
			row.timer = nil
			row.leave:Play()
		end)
	end

	local handle: Handle
	handle = table.freeze({
		instance = stack,
		show = show,
		setPlace = function(width: number, top: number, count: number, shift: number?)
			limit = count
			padding.PaddingTop = UDim.new(0, top)
			-- The messages are in the middle of what the padding leaves.
			padding.PaddingRight = UDim.new(0, 2 * (shift or 0))
			resize(rows, width)
			trim(rows, count)
		end,
		destroy = function()
			destroyed = true
			for _, row in rows do
				dismiss(row)
			end
			forget(handle)
			trove:Destroy()
		end,
	})
	stack.Parent = parent
	table.insert(stacks, handle)
	return handle
end

-- Shows a message on the stack created last. Without a stack there is nowhere to show it.
function Toast.show(text: string, tone: Tone)
	local stack = stacks[#stacks]
	if stack then
		stack.show(text, tone)
	end
end

return Toast
