--!strict
-- Window: the frame of every panel: a bright header with a title, a sticker icon and a close
-- button, over a studded body of night blue. It opens with a bounce, keeps the gamepad inside it and
-- grows with the screen.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Assets = require(script.Parent.Parent.Assets)
local Motion = require(script.Parent.Parent.Motion)
local Theme = require(script.Parent.Parent.Theme)
local Button = require(script.Parent.Button)
local Face = require(script.Parent.Face)
local Icon = require(script.Parent.Icon)
local Layers = require(script.Parent.Layers)

local COLORS = Theme.Colors
local SIZES = Theme.Sizes
local WINDOW = SIZES.Window
local LINE = SIZES.WindowLine
local ICON = SIZES.WindowIcon
local TITLE = SIZES.WindowTitle
local CLOSE = SIZES.WindowClose
local CENTER = Vector2.new(0.5, 0.5)
-- The header goes over the body and the line behind it.
local HEADER_Z = 2

export type Props = {
	read title: string,
	-- A key of Theme.Colors.Headers; "image" draws the header texture of Assets.
	read header: string,
	-- A key of Assets.Icons: a sticker that overflows the top left corner.
	read icon: string?,
	-- Called when the player closes the window with its close button.
	read onClose: (() -> ())?,
	-- The largest size the window takes, in reference px; Theme's when absent. Where its layer
	-- is smaller, the window shrinks to fit inside it.
	read size: Vector2?,
}

export type Handle = {
	-- Born hidden and centered in its layer, as large as `size` and never larger than the layer.
	read instance: Frame,
	-- Where the screen puts its content.
	read body: Frame,
	read closeButton: Button.Handle,
	read open: () -> (),
	-- Closes without calling `onClose`: whoever calls already knows.
	read close: () -> (),
	read destroy: () -> (),
}

-- Puts on a close button the hint of how to go back.
export type BackHint = (closeButton: GuiObject) -> { read destroy: () -> () }

local Window = {}

local backHint: BackHint? = nil

-- Gives every window built from now on the hint `build` makes for its close button: App calls it, since
-- a window knows nothing of the devices.
function Window.setBackHint(build: BackHint?)
	backHint = build
end

local function buildBody(content: Frame): Frame
	local outline = SIZES.Outline
	-- A second, thinner frame that peeks out behind the header.
	local line = Layers.frame("BodyLine", content)
	line.Position = UDim2.fromOffset(outline + 1, WINDOW.Header - LINE.Rise)
	line.Size = UDim2.new(1, -2 * (outline + 1) - 3, 1, LINE.Rise - WINDOW.Header - 4)
	Layers.stroke(line, COLORS.White, LINE.Stroke, LINE.Fade)

	local position = UDim2.fromOffset(outline, WINDOW.Header)
	local size = UDim2.new(1, -2 * outline - 1, 1, -WINDOW.Header - outline)
	-- What is painted goes in a frame of its own: a list in the body would lay it out as one more row.
	local back = Layers.frame("BodyBack", content)
	back.Position, back.Size = position, size
	Layers.corner(back, outline)
	Layers.paint(back, COLORS.WindowBody)
	Layers.studs(back, true)
	Layers.line(back, SIZES.Bevel.Inset, COLORS.SlotLine, SIZES.Bevel.Faint)

	local body = Layers.frame("Body", content)
	body.Position, body.Size = position, size
	Layers.corner(body, outline)
	Layers.stroke(body, COLORS.BodyStroke, outline)
	return body
end

local function buildHeader(content: Frame, props: Props): Frame
	local gradient = COLORS.Headers[props.header]
	if gradient == nil then
		error(`Window: unknown header "{props.header}"`, 3)
	end
	local outline = SIZES.Outline
	local header = Layers.frame("Header", content)
	header.BackgroundTransparency = 0
	header.BackgroundColor3 = COLORS.HeaderBase
	header.Size = UDim2.new(1, 0, 0, WINDOW.Header)
	header.ZIndex = HEADER_Z
	Layers.corner(header, WINDOW.Corner)

	local face = Face.new(header, SIZES.HeaderFace, { Face = gradient, Outline = COLORS.Black })
	face.group.Position = UDim2.fromOffset(outline, outline)
	face.group.Size = UDim2.new(1, -2 * outline, 1, -2 * outline)
	if props.header == "image" then
		local image = Instance.new("ImageLabel")
		image.Name = "Texture"
		image.BackgroundTransparency = 1
		image.Image = Assets.Textures.Header
		image.Size = UDim2.fromScale(1, 1)
		image.ZIndex = Layers.Z.Studs
		image.Parent = face.group
	end
	return header
end

-- The title, between the sticker and the close button.
local function buildTitle(header: Frame, props: Props)
	local left = if props.icon then TITLE.Start else TITLE.Padding
	local title = Layers.text(header, {
		name = "Title",
		text = props.title,
		font = Theme.Fonts.Heavy,
		size = SIZES.Text.title.Size,
		stroke = SIZES.Text.title.Stroke,
		tint = COLORS.StrokeTitle,
		extruded = false,
		align = Enum.TextXAlignment.Left,
	})
	title.box.AnchorPoint = Vector2.new(0, 0.5)
	title.box.Position = UDim2.new(0, left, 0.5, 0)
	title.box.Size = UDim2.new(1, -(left + 2 * CLOSE.Inset), 0, SIZES.Text.title.Height)
end

local function buildIcon(header: Frame, name: string): Icon.Handle
	local icon = Icon.new(header, { name = name, size = ICON.Size })
	icon.instance.Position = UDim2.fromOffset(-ICON.Overflow, -ICON.Overflow)
	icon.instance.Rotation = ICON.Tilt
	icon.instance.ZIndex = Layers.Z.Sticker
	return icon
end

local function buildClose(header: Frame, onActivated: () -> ()): Button.Handle
	local close = Button.new(header, {
		text = "X",
		theme = "close",
		style = "Chunky",
		onActivated = onActivated,
	})
	close.instance.Name = "Close"
	close.instance.AnchorPoint = CENTER
	close.instance.Position = UDim2.new(1, -CLOSE.Inset, 0.5, -CLOSE.Lift)
	close.instance.Size = UDim2.fromOffset(CLOSE.Size, CLOSE.Size)
	close.instance.ZIndex = Layers.Z.Sticker
	close.instance.SelectionOrder = CLOSE.Order
	return close
end

-- The window and, inside it, what slides and scales when it opens and closes. It takes `size`
-- where its layer has room and shrinks with the layer where it has not, so it never spills off
-- a small screen.
local function buildRoot(size: Vector2): (Frame, Frame, UIScale)
	local frame = Layers.frame("Window", nil)
	frame.AnchorPoint = CENTER
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.new(1, -2 * WINDOW.Margin, 1, -2 * WINDOW.Margin)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = size
	limit.Parent = frame
	frame.Visible = false
	-- A tap on the panel stops here instead of reaching the game under it.
	frame.Active = true
	-- The gamepad moves among what is inside the window and does not leave it.
	frame.SelectionGroup = true
	frame.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
	frame.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
	frame.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
	frame.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
	local content = Layers.frame("Content", frame)
	content.AnchorPoint = CENTER
	content.Position = UDim2.fromScale(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Name = "Scale"
	scale.Parent = content
	return frame, content, scale
end

-- How much larger than its layer makes it a window is on a screen of `size` real px: what of the screen
-- the layer, which grows no more than MaxScale, leaves.
function Window.growthFor(size: Vector2): number
	local fit = math.min(size.X / SIZES.Reference.X, size.Y / SIZES.Reference.Y)
	return math.clamp(fit / SIZES.MaxScale, 1, WINDOW.MaxGrowth)
end

-- Keeps `frame` as large as the screen `parent` covers asks for.
local function grow(frame: Frame, parent: Instance, trove: Packages.Trove)
	if not parent:IsA("GuiBase2d") then
		return
	end
	local growth = Instance.new("UIScale")
	growth.Name = "Growth"
	local function follow()
		growth.Scale = Window.growthFor(parent.AbsoluteSize)
	end
	trove:Connect(parent:GetPropertyChangedSignal("AbsoluteSize"), follow)
	follow()
	growth.Parent = frame
end

-- Creates the window under `parent`, hidden, and returns its handle. Throws for an unknown
-- header or icon.
function Window.new(parent: Instance, props: Props): Handle
	local trove = Trove.new()
	local frame, content, scale = buildRoot(props.size or WINDOW.Size)
	trove:Add(frame)
	local target: Motion.WindowTarget =
		{ instance = frame, content = content, scale = scale, trove = trove }
	local body = buildBody(content)
	local header = buildHeader(content, props)
	buildTitle(header, props)
	if props.icon then
		Layers.own(trove, buildIcon(header, props.icon))
	end
	-- A handle kept after `destroy` must not build tweens in a trove that is gone.
	local destroyed = false
	local function close()
		if not destroyed then
			Motion.closeWindow(target)
		end
	end
	local closeButton = buildClose(header, function()
		close()
		if props.onClose then
			props.onClose()
		end
	end)
	Layers.own(trove, closeButton)
	if backHint then
		Layers.own(trove, backHint(closeButton.instance))
	end
	grow(frame, parent, trove)
	frame.Parent = parent

	return table.freeze({
		instance = frame,
		body = body,
		closeButton = closeButton,
		open = function()
			if not destroyed then
				Motion.openWindow(target)
			end
		end,
		close = close,
		destroy = function()
			destroyed = true
			trove:Destroy()
		end,
	})
end

return Window
