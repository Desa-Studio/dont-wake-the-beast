--!strict
-- Layers: what every piece is built from, ported from the builders of Stud UI Clean: outlines,
-- gradients, hard-edged reflections, studs, inner lines, and text with an outline tinted like
-- the surface under it and an offset copy. A layer is parented when it is made: the piece that
-- calls gives its own root a Parent last.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Assets = require(script.Parent.Parent.Assets)
local Theme = require(script.Parent.Parent.Theme)
local Base = require(script.Base)
local TextLayer = require(script.Text)

local COLORS = Theme.Colors
local SIZES = Theme.Sizes
local FULL = Base.FULL
local CENTER = Vector2.new(0.5, 0.5)
-- The gap between the two edges of a reflection band: narrow enough to look like a hard edge.
local BAND_EDGE = 0.001
local Z = Base.Z

export type TextSpec = TextLayer.TextSpec
export type Text = TextLayer.Text

-- What a pressable piece is made of: the button takes the touch and keeps its size while the
-- body grows and shrinks inside it, so a press moves no neighbor and loses no touch area.
export type Pressable = {
	read button: ImageButton,
	read body: Frame,
	read scale: UIScale,
	read ring: Frame,
}

-- What the engine events of a pressable piece call. Its handle exposes these same functions, so
-- a screen or a test drives the piece exactly as the engine does.
export type Handlers = {
	-- The pointer or the gamepad focus is on the piece, or left it.
	read hover: (over: boolean) -> (),
	read press: () -> (),
	read release: () -> (),
	-- `inputType` is what activated the piece; nil when code activates it.
	read activate: (inputType: Enum.UserInputType?) -> (),
}

local Layers = {}

Layers.Z = Z

-- Makes `trove` take `piece` down with everything else it holds.
function Layers.own(trove: Packages.Trove, piece: { read destroy: () -> () })
	trove:Add(function()
		piece.destroy()
	end)
end

-- A frame that covers its parent and draws nothing but what is put in it.
Layers.frame = Base.frame
-- Rounds the corners of `parent`; a radius of 0 or less leaves them sharp.
Layers.corner = Base.corner
-- An outline around `parent`.
Layers.stroke = Base.stroke

-- Paints `frame` itself with a gradient, top to bottom unless `turn` says otherwise. The
-- gradient keeps the corners of the frame, which a frame laid over it would not.
function Layers.paint(frame: GuiObject, colors: ColorSequence, turn: number?): UIGradient
	frame.BackgroundTransparency = 0
	frame.BackgroundColor3 = COLORS.White
	local gradient = Instance.new("UIGradient")
	gradient.Color = colors
	gradient.Rotation = turn or 90
	gradient.Parent = frame
	return gradient
end

-- A frame that covers `parent` with a gradient: for a parent that clips or has sharp corners.
function Layers.fill(parent: Instance, colors: ColorSequence, turn: number?): UIGradient
	local frame = Layers.frame("Fill", nil)
	frame.ZIndex = Z.Fill
	local gradient = Layers.paint(frame, colors, turn)
	frame.Parent = parent
	return gradient
end

-- The transparency of a reflection: opaque nowhere, and see-through only inside each band.
local function bands(shine: Theme.Shine): NumberSequence
	local keypoints = { NumberSequenceKeypoint.new(0, 1) }
	for index = 1, #shine.Bands, 3 do
		local from, to, fade = shine.Bands[index], shine.Bands[index + 1], shine.Bands[index + 2]
		table.insert(keypoints, NumberSequenceKeypoint.new(from, 1))
		table.insert(keypoints, NumberSequenceKeypoint.new(from + BAND_EDGE, fade))
		table.insert(keypoints, NumberSequenceKeypoint.new(to, fade))
		table.insert(keypoints, NumberSequenceKeypoint.new(to + BAND_EDGE, 1))
	end
	table.insert(keypoints, NumberSequenceKeypoint.new(1, 1))
	return NumberSequence.new(keypoints)
end

-- Diagonal streaks of `color` over `parent`: the glass reflections, drawn without an image.
function Layers.shine(parent: Instance, shine: Theme.Shine, color: Color3): Frame
	local frame = Layers.frame("Shine", nil)
	frame.BackgroundTransparency = 0
	frame.BackgroundColor3 = color
	frame.ZIndex = Z.Shine
	local gradient = Instance.new("UIGradient")
	gradient.Transparency = bands(shine)
	gradient.Rotation = shine.Turn
	gradient.Parent = frame
	frame.Parent = parent
	return frame
end

-- The stud texture over `parent`: fading in towards a corner on a face, even on a flat panel.
function Layers.studs(parent: Instance, fades: boolean): ImageLabel
	local studs = Instance.new("ImageLabel")
	studs.Name = "Studs"
	studs.BackgroundTransparency = 1
	studs.Image = Assets.Textures.Studs
	studs.ScaleType = Enum.ScaleType.Tile
	studs.TileSize = UDim2.fromOffset(SIZES.Studs.Tile, SIZES.Studs.Tile)
	studs.Size = FULL
	studs.ZIndex = Z.Studs
	if fades then
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = SIZES.Studs.Turn
		gradient.Transparency = NumberSequence.new(1, SIZES.Studs.Fade)
		gradient.Parent = studs
	else
		studs.ImageTransparency = SIZES.Studs.Flat
	end
	studs.Parent = parent
	return studs
end

-- A thin line inside the edge of `parent`, `inset` pixels in from each side.
function Layers.line(parent: Instance, inset: number, color: Color3, fade: number): UIStroke
	local frame = Layers.frame("Line", nil)
	-- The line follows the rounding its parent already has.
	local rounding = parent:FindFirstChildOfClass("UICorner")
	if rounding then
		Layers.corner(frame, rounding.CornerRadius.Offset - inset)
	end
	frame.AnchorPoint = CENTER
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.new(1, -2 * inset, 1, -2 * inset)
	frame.ZIndex = Z.Line
	local stroke = Layers.stroke(frame, color, SIZES.Bevel.Stroke, fade)
	frame.Parent = parent
	return stroke
end

-- Outlined text in a box the caller sizes and places. An extruded text has its offset copy.
Layers.text = TextLayer.text
-- Writes `value` on a text and on its offset copy.
Layers.write = TextLayer.write
-- Gives the outline of a text, and its offset copy, another color.
Layers.tint = TextLayer.tint

-- The ring the engine draws around the piece that has the gamepad focus: a white line with a dark one that
-- sticks out from under it, so that it is seen from a sofa and on a button of any color.
local function ringOf(corner: number): Frame
	local gap = SIZES.Focus.Gap
	local ring = Layers.frame("Focus", nil)
	-- The engine ignores the AnchorPoint of a selection image: it is placed by its corner.
	ring.Position = UDim2.fromOffset(-gap, -gap)
	ring.Size = UDim2.new(1, 2 * gap, 1, 2 * gap)
	Layers.corner(ring, corner + gap)
	Layers.stroke(ring, COLORS.StrokeDark, SIZES.Focus.Stroke + SIZES.Focus.Edge)
	local light = Layers.frame("Light", ring)
	light.Size = UDim2.fromScale(1, 1)
	Layers.corner(light, corner + gap)
	Layers.stroke(light, COLORS.White, SIZES.Focus.Stroke)
	return ring
end

Layers.ring = ringOf

-- A button of `size` that draws nothing itself, with the body the piece fills. Neither the
-- button nor its ring has a parent yet: the piece owns both and destroys both.
function Layers.pressable(name: string, size: Vector2, corner: number): Pressable
	local button = Instance.new("ImageButton")
	button.Name = name
	button.AutoButtonColor = false
	button.BackgroundTransparency = 1
	button.Image = ""
	button.Size = UDim2.fromOffset(size.X, size.Y)
	button.Selectable = true
	local ring = ringOf(corner)
	button.SelectionImageObject = ring
	local limit = Instance.new("UISizeConstraint")
	limit.MinSize = Vector2.new(SIZES.MinTouch, SIZES.MinTouch)
	limit.Parent = button
	local body = Layers.frame("Body", nil)
	body.AnchorPoint = CENTER
	body.Position = UDim2.fromScale(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Name = "Scale"
	scale.Parent = body
	body.Parent = button
	return table.freeze({ button = button, body = body, scale = scale, ring = ring })
end

-- Connects the engine events of `button` to `handlers`, in `trove`. Only a mouse hovers: a touch
-- that counted as a hover would leave the piece grown after the finger is gone.
function Layers.wire(button: GuiButton, trove: Packages.Trove, handlers: Handlers)
	local function leave()
		handlers.hover(false)
		-- A pointer or a focus that leaves the piece lets go of it.
		handlers.release()
	end
	trove:Connect(button.InputBegan, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			handlers.hover(true)
		end
	end)
	trove:Connect(button.InputEnded, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			leave()
		elseif input.UserInputType == Enum.UserInputType.Touch then
			-- A finger that slides off the piece never gets to MouseButton1Up.
			handlers.release()
		end
	end)
	trove:Connect(button.SelectionGained, function()
		handlers.hover(true)
	end)
	trove:Connect(button.SelectionLost, leave)
	trove:Connect(button.MouseButton1Down, function()
		handlers.press()
	end)
	trove:Connect(button.MouseButton1Up, function()
		handlers.release()
	end)
	trove:Connect(button.Activated, function(input: InputObject)
		handlers.activate(input.UserInputType)
	end)
end

return Layers
