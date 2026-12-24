--!strict
-- TextField: a box to type a short text in: a sunk, studded slot whose edge lights up while it has the
-- keyboard. It shakes when what was typed is wrong and pops when it is right. What is typed goes to
-- whoever made it and is shown to nobody else.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Theme = require(script.Parent.Parent.Theme)
local Layers = require(script.Parent.Layers)

local COLORS = Theme.Colors
local PLACE = Theme.Gifts.Field
local TIMING = Theme.Motion
local CENTER = UDim2.fromScale(0.5, 0.5)

export type Props = {
	read placeholder: string,
	-- How many characters it takes: the rest is cut as it is typed.
	read maxLength: number,
	-- Called with the text when the player presses Enter.
	read onSubmit: (text: string) -> (),
}

export type Handle = {
	-- As large as its parent: the screen resizes and places it.
	read instance: Frame,
	read box: TextBox,
	read text: () -> string,
	read clear: () -> (),
	-- Whether it takes what is typed; the text stays.
	read setEnabled: (enabled: boolean) -> (),
	read shake: () -> (),
	read pop: () -> (),
	-- What the engine calls when the box gets the keyboard and when it loses it.
	read focus: () -> (),
	read blur: (hasEntered: boolean) -> (),
	read destroy: () -> (),
}

local TextField = {}

-- The slot: its color, studs and a shade at the top that sinks it. Returns the edge that lights up.
local function buildSlot(body: Frame): UIStroke
	Layers.corner(body, PLACE.Corner)
	body.BackgroundTransparency = 0
	body.BackgroundColor3 = COLORS.Slot
	local studs = Layers.studs(body, true)
	Layers.corner(studs, PLACE.Corner)
	local shade = Layers.frame("Shade", body)
	shade.BackgroundTransparency = 0
	shade.BackgroundColor3 = COLORS.Black
	shade.ZIndex = Layers.Z.Gloss
	Layers.corner(shade, PLACE.Corner)
	local fade = Instance.new("UIGradient")
	fade.Rotation = 90
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, PLACE.Shade),
		NumberSequenceKeypoint.new(0.4, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	fade.Parent = shade
	return Layers.stroke(body, COLORS.SlotLine, PLACE.Stroke)
end

local function buildBox(body: Frame, props: Props): TextBox
	local box = Instance.new("TextBox")
	box.Name = "TextBox"
	box.BackgroundTransparency = 1
	box.Position = UDim2.fromOffset(PLACE.Padding, 0)
	box.Size = UDim2.new(1, -2 * PLACE.Padding, 1, 0)
	box.FontFace = Theme.Fonts.Heavy
	box.TextSize = PLACE.Text
	box.TextColor3 = COLORS.White
	box.TextXAlignment = Enum.TextXAlignment.Center
	box.TextTruncate = Enum.TextTruncate.AtEnd
	box.PlaceholderText = props.placeholder
	box.PlaceholderColor3 = PLACE.Placeholder
	box.Text = ""
	box.ClearTextOnFocus = false
	box.MultiLine = false
	box.ZIndex = Layers.Z.Text
	local outline = Instance.new("UIStroke")
	outline.Color = COLORS.StrokeDark
	outline.Thickness = PLACE.TextStroke
	outline.Parent = box
	box.Parent = body
	return box
end

-- What moves a field: its edge lights up and goes out, and it settles after a pop or a shake.
type Moves = { read light: Tween, read dim: Tween, read shake: () -> (), read pop: () -> () }

local function buildMoves(body: Frame, edge: UIStroke, trove: Packages.Trove): Moves
	local scale = Instance.new("UIScale")
	scale.Name = "Scale"
	scale.Parent = body
	local settle: Tween = trove:Add(TweenService:Create(scale, TIMING.Release, { Scale = 1 }))
	-- There and back `Shakes` times, and it ends where it started.
	local shaking: Tween = trove:Add(
		TweenService:Create(
			body,
			TweenInfo.new(
				PLACE.ShakeSeconds,
				Enum.EasingStyle.Sine,
				Enum.EasingDirection.InOut,
				PLACE.Shakes,
				true
			),
			{ Position = CENTER + UDim2.fromOffset(PLACE.ShakePixels, 0) }
		)
	)
	return {
		light = trove:Add(TweenService:Create(edge, TIMING.Hover, { Color = COLORS.Highlight })),
		dim = trove:Add(TweenService:Create(edge, TIMING.Hover, { Color = COLORS.SlotLine })),
		shake = function()
			shaking:Cancel()
			body.Position = CENTER
			shaking:Play()
		end,
		pop = function()
			scale.Scale = TIMING.PopScale
			settle:Play()
		end,
	}
end

-- Cuts what `box` holds to `maxLength`.
local function limitLength(box: TextBox, maxLength: number)
	if #box.Text > maxLength then
		box.Text = string.sub(box.Text, 1, maxLength)
	end
end

-- Builds a field in `parent`.
function TextField.new(parent: Instance, props: Props): Handle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame("Field", nil))
	local body = Layers.frame("Body", root)
	body.AnchorPoint = Vector2.new(0.5, 0.5)
	body.Position = CENTER
	local edge = buildSlot(body)
	local box = buildBox(body, props)
	local ring: Frame = trove:Add(Layers.ring(PLACE.Corner))
	box.SelectionImageObject = ring
	local moves = buildMoves(body, edge, trove)
	trove:Connect(box:GetPropertyChangedSignal("Text"), function()
		limitLength(box, props.maxLength)
	end)
	local function focus()
		moves.dim:Cancel()
		moves.light:Play()
	end
	local function blur(hasEntered: boolean)
		moves.light:Cancel()
		moves.dim:Play()
		if hasEntered then
			props.onSubmit(box.Text)
		end
	end
	trove:Connect(box.Focused, focus)
	trove:Connect(box.FocusLost, blur)
	root.Parent = parent
	return table.freeze({
		instance = root,
		box = box,
		text = function(): string
			return box.Text
		end,
		clear = function()
			box.Text = ""
		end,
		setEnabled = function(enabled: boolean)
			box.TextEditable = enabled
		end,
		shake = moves.shake,
		pop = moves.pop,
		focus = focus,
		blur = blur,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return TextField
