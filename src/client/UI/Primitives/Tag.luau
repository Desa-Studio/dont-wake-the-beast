--!strict
-- Tag: a small tilted sticker with one word on it, over a corner of something else: a gradient under
-- studs, an outline and an inner line. It takes no touch: what it is stuck on does.
local Theme = require(script.Parent.Parent.Theme)
local Layers = require(script.Parent.Layers)

local COLORS = Theme.Colors
local TAG = Theme.Sizes.Tag

export type Props = {
	read text: string,
	read colors: ColorSequence,
}

export type Handle = {
	-- As large as the Theme says: whoever makes it places it.
	read instance: Frame,
	read destroy: () -> (),
}

local Tag = {}

-- Creates the tag under `parent` and returns its handle.
function Tag.new(parent: Instance, props: Props): Handle
	local frame = Layers.frame("Tag", nil)
	frame.Size = UDim2.fromOffset(TAG.Size.X, TAG.Size.Y)
	frame.Rotation = TAG.Tilt
	frame.ZIndex = Layers.Z.Sticker
	Layers.corner(frame, TAG.Corner)
	Layers.stroke(frame, COLORS.StrokeDark, TAG.Stroke)
	Layers.paint(frame, props.colors)
	Layers.studs(frame, true)
	Layers.line(frame, Theme.Sizes.Bevel.Inset, COLORS.White, Theme.Sizes.Bevel.Fade)
	Layers.text(frame, {
		name = "Text",
		text = props.text,
		font = Theme.Fonts.Heavy,
		size = TAG.Text,
		stroke = TAG.TextStroke,
		tint = COLORS.StrokeDark,
		extruded = true,
	})
	frame.Parent = parent
	return table.freeze({
		instance = frame,
		destroy = function()
			frame:Destroy()
		end,
	})
end

return Tag
