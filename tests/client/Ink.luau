--!strict
-- Ink: where the letters of a text are drawn, for Layouts: a label may be far wider than what it says, and a
-- button over its empty end covers nothing.
local Ink = {}

-- How much of the free room goes before the letters of `label`: 0 none, 1 all of it.
local function alignOf(label: TextLabel): Vector2
	local across, down = label.TextXAlignment, label.TextYAlignment
	local x = if across == Enum.TextXAlignment.Left
		then 0
		elseif across == Enum.TextXAlignment.Right then 1
		else 0.5
	local y = if down == Enum.TextYAlignment.Top
		then 0
		elseif down == Enum.TextYAlignment.Bottom then 1
		else 0.5
	return Vector2.new(x, y)
end

-- Where in `rect`, its box, the letters of `label` are.
function Ink.of(label: TextLabel, rect: Rect): Rect
	local box = Vector2.new(rect.Width, rect.Height)
	local size = label.TextBounds:Min(box)
	local from = rect.Min + (box - size) * alignOf(label)
	return Rect.new(from, from + size)
end

return Ink
