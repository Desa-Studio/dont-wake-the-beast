--!strict
-- Label: outlined text with its offset copy, in the three sizes of the interface. It pops when
-- its text changes, so a number that moves catches the eye.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Theme = require(script.Parent.Parent.Theme)
local Layers = require(script.Parent.Layers)

local COLORS = Theme.Colors
local TIMING = Theme.Motion

export type Size = "small" | "body" | "title"
export type Align = "left" | "center" | "right"

export type Props = {
	read text: string,
	read size: Size,
	-- Where the text sits in the width of the label; centered when absent.
	read align: Align?,
	-- The colors of the text, top to bottom; those of every text when absent.
	read fill: ColorSequence?,
}

export type Handle = {
	-- As wide as its parent and as tall as its size asks: the screen resizes and places it.
	read instance: Frame,
	read setText: (text: string) -> (),
	-- Writes a number that moves with every frame, without the pop: it would never end, and a long number
	-- would stay larger than its place.
	read setLive: (text: string) -> (),
	-- Gives the text other colors, top to bottom; those of every text for nil.
	read setFill: (fill: ColorSequence?) -> (),
	read setAlign: (align: Align) -> (),
	read destroy: () -> (),
}

local ALIGNMENTS: { [string]: Enum.TextXAlignment } = {
	left = Enum.TextXAlignment.Left,
	center = Enum.TextXAlignment.Center,
	right = Enum.TextXAlignment.Right,
}
table.freeze(ALIGNMENTS)

local Label = {}

-- Writes the text of `props` in `frame`. It scales around the center of its box, so a pop does not move
-- the label.
local function write(frame: Frame, props: Props): Layers.Text
	local shape = Theme.Sizes.Text[props.size]
	local text = Layers.text(frame, {
		name = "Text",
		text = props.text,
		font = Theme.Fonts.Heavy,
		size = shape.Size,
		stroke = shape.Stroke,
		tint = COLORS.StrokeDark,
		extruded = true,
		align = ALIGNMENTS[props.align or "center"],
		fill = props.fill or COLORS.TextFill,
	})
	text.box.AnchorPoint = Vector2.new(0.5, 0.5)
	text.box.Position = UDim2.fromScale(0.5, 0.5)
	return text
end

-- Creates the label under `parent` and returns its handle.
function Label.new(parent: Instance, props: Props): Handle
	local trove = Trove.new()
	local frame: Frame = trove:Add(Layers.frame("Label", nil))
	frame.Size = UDim2.new(1, 0, 0, Theme.Sizes.Text[props.size].Height)
	local text = write(frame, props)
	local scale = Instance.new("UIScale")
	scale.Name = "Scale"
	scale.Parent = text.box
	local pop: Tween = trove:Add(TweenService:Create(scale, TIMING.Pop, { Scale = 1 }))
	frame.Parent = parent

	return table.freeze({
		instance = frame,
		setText = function(value: string)
			if value == text.front.Text then
				return
			end
			Layers.write(text, value)
			scale.Scale = TIMING.PopScale
			pop:Play()
		end,
		setLive = function(value: string)
			Layers.write(text, value)
		end,
		setFill = function(fill: ColorSequence?)
			local gradient = text.front:FindFirstChildOfClass("UIGradient")
			if gradient then
				gradient.Color = fill or COLORS.TextFill
			end
		end,
		setAlign = function(align: Align)
			for _, label in { text.front, text.shadow } do
				label.TextXAlignment = ALIGNMENTS[align]
			end
		end,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return Label
