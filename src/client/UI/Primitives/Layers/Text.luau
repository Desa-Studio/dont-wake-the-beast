--!strict
-- Text: outlined text with an outline tinted like the surface under it and an offset copy,
-- ported from the text builder of Stud UI Clean.
local Theme = require(script.Parent.Parent.Parent.Theme)
local Base = require(script.Parent.Base)

local COLORS = Theme.Colors
local SIZES = Theme.Sizes
local Z = Base.Z

export type TextSpec = {
	-- The name of the label; its offset copy is `<name>Shadow`.
	read name: string,
	read text: string,
	read font: Font,
	-- The largest size, at the scale of the reference screen: a text that does not fit its box shrinks.
	read size: number,
	read stroke: number,
	-- The color of the outline and of the offset copy.
	read tint: Color3,
	read extruded: boolean,
	read align: Enum.TextXAlignment?,
	read fill: ColorSequence?,
}

export type Text = {
	read box: Frame,
	read front: TextLabel,
	read shadow: TextLabel?,
	-- The outlines of the label and of its copy.
	read outlines: { UIStroke },
}

local TextLayer = {}

-- The side of the ruler of a text, in px: smaller than any text, so it never takes room of its own.
local RULER = 10

-- Keeps the largest size of `limits`, `size` px, in step with the scale `box` is drawn at: the engine
-- scales the box and not that size, so on a big screen the letters stayed small. A ruler nobody sees
-- tells the scale, and what listens to it goes with it. Under 1 the size stays: a phone needs the letters as large as they fit.
local function followScale(box: Frame, limits: { UITextSizeConstraint }, size: number)
	local ruler = Base.frame("Ruler", box)
	ruler.Size = UDim2.fromOffset(RULER, RULER)
	ruler.Visible = false
	local shown = size
	ruler:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		local largest = math.round(size * math.max(ruler.AbsoluteSize.Y / RULER, 1))
		if largest ~= shown then
			shown = largest
			for _, limit in limits do
				limit.MaxTextSize = largest
			end
		end
	end)
end

local function labelOf(
	spec: TextSpec,
	name: string,
	color: Color3
): (TextLabel, UIStroke, UITextSizeConstraint)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Size = Base.FULL
	label.FontFace = spec.font
	label.Text = spec.text
	label.TextColor3 = color
	label.TextScaled = true
	label.TextXAlignment = spec.align or Enum.TextXAlignment.Center
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = spec.size
	limit.Parent = label
	local outline = Base.stroke(label, spec.tint, spec.stroke)
	outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	return label, outline, limit
end

-- Outlined text in a box the caller sizes and places. An extruded text has its offset copy.
function TextLayer.text(parent: Instance, spec: TextSpec): Text
	local box = Base.frame(spec.name .. "Box", nil)
	box.ZIndex = Z.Text
	local front, outline, limit = labelOf(spec, spec.name, COLORS.White)
	front.ZIndex = Z.Text
	if spec.fill then
		local gradient = Instance.new("UIGradient")
		gradient.Color = spec.fill
		gradient.Rotation = 90
		gradient.Parent = front
	end
	local outlines, limits = { outline }, { limit }
	local shadow: TextLabel? = nil
	if spec.extruded then
		local copy, copyOutline, copyLimit = labelOf(spec, spec.name .. "Shadow", spec.tint)
		copy.Position = UDim2.fromOffset(0, SIZES.TextOffset)
		copy.ZIndex = Z.Shadow
		copy.Parent = box
		table.insert(outlines, copyOutline)
		table.insert(limits, copyLimit)
		shadow = copy
	end
	front.Parent = box
	followScale(box, limits, spec.size)
	box.Parent = parent
	return table.freeze({ box = box, front = front, shadow = shadow, outlines = outlines })
end

-- Writes `value` on a text and on its offset copy.
function TextLayer.write(text: Text, value: string)
	text.front.Text = value
	if text.shadow then
		text.shadow.Text = value
	end
end

-- Gives the outline of a text, and its offset copy, another color.
function TextLayer.tint(text: Text, color: Color3)
	for _, outline in text.outlines do
		outline.Color = color
	end
	if text.shadow then
		text.shadow.TextColor3 = color
	end
end

return table.freeze(TextLayer)
