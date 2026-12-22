--!strict
-- Toast: short messages that drop in at the top of the screen and leave on their own. A stack
-- is built once with all its rows; a message takes a free row, or the oldest one.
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
	-- How wide the messages are, for a screen without room for a whole one.
	read setWidth: (width: number) -> (),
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
	}
end

local function buildStack(): Frame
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
	return stack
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

-- The row a new message takes: a free one, or the one that has shown its message the longest.
local function pick(rows: { Row }): Row
	local chosen = rows[1]
	for _, row in rows do
		if row.turn < chosen.turn then
			chosen = row
		end
	end
	return chosen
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
	local stack: Frame = trove:Add(buildStack())
	local seconds = props.seconds or TIMING.Toast.Seconds
	local rows = buildRows(stack, trove)
	local turn = 0
	-- A handle kept after `destroy` must not schedule a timer nobody will cancel.
	local destroyed = false

	local function show(text: string, tone: Tone)
		if destroyed then
			return
		end
		local row = pick(rows)
		dismiss(row)
		turn += 1
		row.turn = turn
		row.fill.Color = COLORS.Toasts[tone]
		Layers.write(row.text, text)
		row.frame.LayoutOrder = turn
		row.frame.Visible = true
		row.scale.Scale = TIMING.Toast.InScale
		row.enter:Play()
		row.timer = task.delay(seconds, function()
			row.timer = nil
			row.leave:Play()
		end)
	end

	local handle: Handle
	handle = table.freeze({
		instance = stack,
		show = show,
		setWidth = function(width: number)
			resize(rows, width)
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
