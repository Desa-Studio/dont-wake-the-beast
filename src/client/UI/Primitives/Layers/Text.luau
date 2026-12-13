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
	-- The largest size: a text that does not fit its box shrinks.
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

local function labelOf(spec: TextSpec, name: string, color: Color3): (TextLabel, UIStroke)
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
	return label, outline
end

-- Outlined text in a box the caller sizes and places. An extruded text has its offset copy.
function TextLayer.text(parent: Instance, spec: TextSpec): Text
	local box = Base.frame(spec.name .. "Box", nil)
	box.ZIndex = Z.Text
	local front, outline = labelOf(spec, spec.name, COLORS.White)
	front.ZIndex = Z.Text
	if spec.fill then
		local gradient = Instance.new("UIGradient")
		gradient.Color = spec.fill
		gradient.Rotation = 90
		gradient.Parent = front
	end
	local outlines = { outline }
	local shadow: TextLabel? = nil
	if spec.extruded then
		local copy, copyOutline = labelOf(spec, spec.name .. "Shadow", spec.tint)
		copy.Position = UDim2.fromOffset(0, SIZES.TextOffset)
		copy.ZIndex = Z.Shadow
		copy.Parent = box
		table.insert(outlines, copyOutline)
		shadow = copy
	end
	front.Parent = box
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
