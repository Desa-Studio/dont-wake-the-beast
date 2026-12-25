--!strict
-- Contrast: how well the letters of a text stand out, from 1, not at all, to 21, black on white, as the
-- accessibility guides of the web count it (WCAG 2). The letters of the interface go over the world, whose
-- color nobody knows: what sets them apart is their outline.
local Contrast = {}

-- How much a channel of a color, from 0 to 1, shines.
local function linear(channel: number): number
	return if channel <= 0.04045 then channel / 12.92 else ((channel + 0.055) / 1.055) ^ 2.4
end

local function luminance(color: Color3): number
	return 0.2126 * linear(color.R) + 0.7152 * linear(color.G) + 0.0722 * linear(color.B)
end

function Contrast.between(one: Color3, other: Color3): number
	local a, b = luminance(one), luminance(other)
	return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05)
end

-- The outline of the letters of `label`, or nil when it has none or draws one around its box instead.
local function outlineOf(label: TextLabel): UIStroke?
	for _, child in label:GetChildren() do
		if
			child:IsA("UIStroke")
			and child.Enabled
			and child.Transparency < 0.5
			and child.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual
		then
			return child
		end
	end
	return nil
end

-- That of the letters of `label` with their outline, where they stand out least; 1 without an outline.
function Contrast.of(label: TextLabel): number
	local outline = outlineOf(label)
	if outline == nil then
		return 1
	end
	local gradient = label:FindFirstChildOfClass("UIGradient")
	if gradient == nil or not gradient.Enabled then
		return Contrast.between(label.TextColor3, outline.Color)
	end
	local least = math.huge
	for _, point in gradient.Color.Keypoints do
		local base, tint = label.TextColor3, point.Value
		local letters = Color3.new(base.R * tint.R, base.G * tint.G, base.B * tint.B)
		least = math.min(least, Contrast.between(letters, outline.Color))
	end
	return least
end

return Contrast
