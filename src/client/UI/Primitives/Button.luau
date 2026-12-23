--!strict
-- Button: the chunky button of the interface, in three styles. Stud is the button of the HUD
-- and the menus, Glossy the one that buys, Chunky the one in the header of a window. It grows
-- under the pointer or the gamepad focus, drops on a press and fades when disabled.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Motion = require(script.Parent.Parent.Motion)
local Theme = require(script.Parent.Parent.Theme)
local Face = require(script.Parent.Face)
local Icon = require(script.Parent.Icon)
local Layers = require(script.Parent.Layers)

local COLORS = Theme.Colors
local SIZES = Theme.Sizes
local ICON = SIZES.ButtonIcon
local TEXT = SIZES.ButtonText
local TILE = SIZES.ButtonTile

export type Props = {
	read text: string,
	-- A key of Theme.ButtonThemes.
	read theme: string,
	read style: Theme.ButtonStyle,
	-- A key of Assets.Icons: a tilted sticker at the left of the label.
	read icon: string?,
	-- Whether it makes no click: a button that is held down.
	read silent: boolean?,
	read onActivated: () -> (),
}

-- The sizes of a tile: its icon, with its middle `Center` px from the top, over a label `Text` px tall,
-- `Padding` px from the sides.
export type TileShape = {
	read Size: Vector2,
	read Icon: number,
	read Center: number,
	read Text: number,
	read Padding: number,
}

export type Handle = {
	-- Born with the size of its style; a screen may resize and place it, never under 44 px.
	read instance: ImageButton,
	read setText: (text: string) -> (),
	read setDisabled: (disabled: boolean) -> (),
	-- Turns the button off while the server answers its press. It looks disabled and keeps the gamepad
	-- focus: moved to the X, the next press would close the panel.
	read setWaiting: (waiting: boolean) -> (),
	read setTheme: (theme: string) -> (),
	-- Changes the sticker for another key of Assets.Icons, or takes it away: the label gets its place.
	read setIcon: (icon: string?) -> (),
	-- Folds the button to a tile, its icon over its label, or gives it back the size of its style. The
	-- tile is Theme.Sizes.ButtonTile unless `shape` is another one.
	read setTile: (tile: boolean, shape: TileShape?) -> (),
	-- What the engine events call (Layers.wire), so a screen or a test can drive the button
	-- without input. `inputType` is what activated it; nil when code does.
	read activate: (inputType: Enum.UserInputType?) -> (),
	read hover: (over: boolean) -> (),
	read press: () -> (),
	read release: () -> (),
	read destroy: () -> (),
}

-- The layers that change after the button is built.
type Parts = {
	body: Frame,
	lip: UIGradient,
	face: Face.Parts,
	text: Layers.Text,
}

-- Whether the button takes no input, which of the two reasons it has, and whether it keeps the focus.
type State = { disabled: boolean, isOff: boolean, isWaiting: boolean, holdsFocus: boolean }

-- The sticker of the button, by its name, and the tile the button is folded to.
type Look = { name: string?, icon: Icon.Handle?, tile: TileShape? }

local Button = {}

local function themeOf(name: string): Theme.ButtonTheme
	local theme = Theme.ButtonThemes[name]
	if theme == nil then
		error(`Button: unknown theme "{name}"`, 3)
	end
	return theme
end

-- The label, in the space the icon leaves. Its box follows the button when a screen resizes it.
local function buildText(body: Frame, props: Props, shape: Theme.ButtonShape): Layers.Text
	local theme = themeOf(props.theme)
	local text = Layers.text(body, {
		name = "Text",
		text = props.text,
		font = shape.Text.Font,
		size = shape.Text.Size,
		stroke = shape.Text.Stroke,
		tint = theme.Text,
		extruded = not shape.Face.Gloss,
	})
	text.box.AnchorPoint = Vector2.new(0, 0.5)
	return text
end

-- Puts the sticker named `name` in `body` in the place of the one `look` has, or none for nil.
local function changeIcon(look: Look, body: Frame, name: string?, shape: Theme.ButtonShape)
	if look.icon then
		look.icon.destroy()
	end
	look.name, look.icon = name, nil
	if name then
		local icon = Icon.new(body, { name = name, size = math.floor(shape.Size.Y * ICON.Size) })
		icon.instance.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.instance.Rotation = ICON.Tilt
		icon.instance.ZIndex = Layers.Z.Icon
		look.icon = icon
	end
end

-- The body is the outline; over it go the lip that gives the thickness and the face.
local function build(body: Frame, props: Props, shape: Theme.ButtonShape): Parts
	local theme = themeOf(props.theme)
	local outline = SIZES.Outline
	body.BackgroundTransparency = 0
	body.BackgroundColor3 = theme.Outline
	Layers.corner(body, shape.Corner)

	local lipFrame = Layers.frame("Lip", body)
	lipFrame.Position = UDim2.new(0, outline, 1, -(shape.Lip + outline))
	lipFrame.Size = UDim2.new(1, -2 * outline, 0, shape.Lip)
	Layers.corner(lipFrame, shape.Face.Corner)
	local lip = Layers.paint(lipFrame, theme.Lip)

	local face = Face.new(body, shape.Face, theme)
	face.group.Position = UDim2.fromOffset(outline, outline)
	face.group.Size = UDim2.new(1, -2 * outline, 1, -shape.FaceCut)

	return { body = body, lip = lip, face = face, text = buildText(body, props, shape) }
end

-- Puts the icon at the left of the label, in a button of its style's size, or over it, in a `tile`.
local function arrange(parts: Parts, look: Look, shape: Theme.ButtonShape)
	local box, tile = parts.text.box, look.tile
	local icon = if look.icon then look.icon.instance else nil
	local height = shape.Size.Y
	if tile then
		box.Position = UDim2.new(0, tile.Padding, 1, -(tile.Text / 2 + shape.FaceCut))
		box.Size = UDim2.new(1, -2 * tile.Padding, 0, tile.Text)
	else
		local left = if icon then math.floor(height * TEXT.Start) else TEXT.Padding
		box.Position = UDim2.new(0, left, 0.5, -shape.Text.Lift)
		box.Size = UDim2.new(1, -(left + TEXT.Padding), TEXT.Height, 0)
	end
	if icon then
		local side = if tile then tile.Icon else math.floor(height * ICON.Size)
		icon.Size = UDim2.fromOffset(side, side)
		icon.Position = if tile
			then UDim2.new(0.5, 0, 0, tile.Center)
			else UDim2.new(0, math.floor(height * ICON.Center), 0.5, -ICON.Lift)
	end
end

-- The size of the button, as its style or as a tile.
local function sizeOf(look: Look, shape: Theme.ButtonShape): UDim2
	local size = if look.tile then look.tile.Size else shape.Size
	return UDim2.fromOffset(size.X, size.Y)
end

local function recolor(parts: Parts, theme: Theme.ButtonTheme)
	parts.body.BackgroundColor3 = theme.Outline
	parts.lip.Color = theme.Lip
	Face.recolor(parts.face, theme)
	Layers.tint(parts.text, theme.Text)
end

-- Fades the face and the label of a button that takes no input and brings it to rest, or gives them
-- back.
local function disable(parts: Parts, motion: Motion.ButtonMotion, disabled: boolean)
	parts.face.group.GroupTransparency = if disabled then TEXT.DisabledFade else 0
	parts.text.front.TextColor3 = if disabled then COLORS.TextDisabled else COLORS.White
	if disabled then
		motion.reset()
	end
end

-- What `setDisabled` and `setWaiting` of the handle do. The screens repeat them several times per second:
-- the rest tween plays once.
local function switchesOf(
	button: ImageButton,
	parts: Parts,
	motion: Motion.ButtonMotion,
	state: State
): ((disabled: boolean) -> (), (waiting: boolean) -> ())
	local function update()
		local disabled = state.isOff or state.isWaiting
		local holdsFocus = state.isWaiting and not state.isOff
		if disabled ~= state.disabled or holdsFocus ~= state.holdsFocus then
			state.holdsFocus = holdsFocus
			Motion.setOff(button, disabled, holdsFocus)
		end
		if disabled ~= state.disabled then
			state.disabled = disabled
			disable(parts, motion, disabled)
		end
	end
	return function(disabled: boolean)
		state.isOff = disabled
		update()
	end, function(waiting: boolean)
		state.isWaiting = waiting
		update()
	end
end

local function motionOf(
	pressable: Layers.Pressable,
	trove: Packages.Trove,
	silent: boolean?
): Motion.ButtonMotion
	return Motion.bindButton({
		instance = pressable.button,
		scale = pressable.scale,
		trove = trove,
		silent = silent,
	})
end

-- What the engine events call. A disabled button stays Active, so a tap on it never falls
-- through to the game; `state.disabled` is what keeps it still and silent.
local function handlersOf(motion: Motion.ButtonMotion, props: Props, state: State): Layers.Handlers
	return table.freeze({
		hover = function(over: boolean)
			motion.hover(over and not state.disabled)
		end,
		press = function()
			if not state.disabled then
				motion.press()
			end
		end,
		release = motion.release,
		activate = function(inputType: Enum.UserInputType?)
			if not state.disabled then
				motion.tap(inputType)
				props.onActivated()
			end
		end,
	})
end

-- Creates the button under `parent` and returns its handle. Throws for an unknown theme or icon.
function Button.new(parent: Instance, props: Props): Handle
	local shape = SIZES.Buttons[props.style]
	local trove = Trove.new()
	local pressable = Layers.pressable("Button", shape.Size, shape.Corner)
	local button: ImageButton = trove:Add(pressable.button)
	trove:Add(pressable.ring)
	local parts = build(pressable.body, props, shape)
	local look: Look = {}
	changeIcon(look, pressable.body, props.icon, shape)
	arrange(parts, look, shape)
	local motion = motionOf(pressable, trove, props.silent)
	local state: State = { disabled = false, isOff = false, isWaiting = false, holdsFocus = false }
	local setDisabled, setWaiting = switchesOf(button, parts, motion, state)
	local handlers = handlersOf(motion, props, state)
	Layers.wire(button, trove, handlers)
	button.Parent = parent

	return table.freeze({
		instance = button,
		setText = function(text: string)
			Layers.write(parts.text, text)
		end,
		setDisabled = setDisabled,
		setWaiting = setWaiting,
		setTheme = function(theme: string)
			recolor(parts, themeOf(theme))
		end,
		setIcon = function(name: string?)
			if name ~= look.name then
				changeIcon(look, pressable.body, name, shape)
				arrange(parts, look, shape)
			end
		end,
		setTile = function(tile: boolean, tileShape: TileShape?)
			look.tile = if tile then tileShape or TILE else nil
			button.Size = sizeOf(look, shape)
			arrange(parts, look, shape)
		end,
		activate = handlers.activate,
		hover = handlers.hover,
		press = handlers.press,
		release = handlers.release,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return Button
