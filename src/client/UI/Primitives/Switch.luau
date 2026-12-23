--!strict
-- Switch: an On/Off switch: a sunk track, green when it is on, with a chunky knob that slides from
-- one end to the other and a word at the end it leaves free, so the color never says it alone. It
-- grows under the pointer or the gamepad focus and drops on a press, like Button.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Motion = require(script.Parent.Parent.Motion)
local Theme = require(script.Parent.Parent.Theme)
local Layers = require(script.Parent.Layers)

local COLORS = Theme.Colors
local OUTLINE = Theme.Sizes.Outline
local PLACE = Theme.Settings.Switch
local RIDGE = PLACE.Ridge
local THEMES = Theme.ButtonThemes
local TEXTS = Copy.Settings
local RIDGES = 3

export type Options = {
	read on: boolean,
	-- Called with the new value each time the player turns it.
	read onChanged: (on: boolean) -> (),
}

export type Handle = {
	read instance: ImageButton,
	-- Shows `on` without calling `onChanged`: whoever calls already knows.
	read setOn: (on: boolean) -> (),
	-- What the engine events call (Layers.wire), so a screen or a test can drive the switch without
	-- input. `inputType` is what activated it; nil when code does.
	read activate: (inputType: Enum.UserInputType?) -> (),
	read hover: (over: boolean) -> (),
	read press: () -> (),
	read release: () -> (),
	read destroy: () -> (),
}

-- What changes when it turns, and its tweens.
type Parts = {
	body: Frame,
	fill: UIGradient,
	words: { [boolean]: Layers.Text },
	knob: Frame,
	slides: { [boolean]: Tween },
	flash: Frame,
	fade: Tween,
}

local Switch = {}

-- Where the left edge of the knob is with the switch `on`.
local function knobPlace(on: boolean): UDim2
	return if on
		then UDim2.new(1, -(PLACE.Knob + PLACE.Inset), 0, PLACE.Inset)
		else UDim2.fromOffset(PLACE.Inset, PLACE.Inset)
end

-- The word of the switch `on`, in the room its knob leaves then.
local function buildWord(track: Frame, on: boolean): Layers.Text
	local word = Layers.text(track, {
		name = if on then "On" else "Off",
		text = if on then TEXTS.On else TEXTS.Off,
		font = Theme.Fonts.Heavy,
		size = PLACE.Text,
		stroke = PLACE.Stroke,
		tint = if on then THEMES.green.Text else THEMES.gray.Text,
		extruded = false,
	})
	local room = PLACE.Knob + 2 * PLACE.Inset
	word.box.Position = UDim2.fromOffset(if on then PLACE.Inset else room, 0)
	word.box.Size = UDim2.new(1, -(room + PLACE.Inset), 1, 0)
	return word
end

-- The track: its color, studs, and a shade at the top that sinks it under the knob.
local function buildTrack(body: Frame): (Frame, UIGradient)
	Layers.corner(body, PLACE.Corner)
	local track = Layers.frame("Track", body)
	track.Position = UDim2.fromOffset(OUTLINE, OUTLINE)
	track.Size = UDim2.new(1, -2 * OUTLINE, 1, -2 * OUTLINE)
	Layers.corner(track, PLACE.Corner - OUTLINE)
	local fill = Layers.paint(track, THEMES.gray.Face)
	local studs = Layers.studs(track, true)
	Layers.corner(studs, PLACE.Corner - OUTLINE)
	local shade = Layers.frame("Shade", track)
	shade.BackgroundTransparency = 0
	shade.BackgroundColor3 = COLORS.Black
	shade.ZIndex = Layers.Z.Gloss
	Layers.corner(shade, PLACE.Corner - OUTLINE)
	local fade = Instance.new("UIGradient")
	fade.Rotation = 90
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, PLACE.Shade),
		NumberSequenceKeypoint.new(0.35, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	fade.Parent = shade
	Layers.line(track, OUTLINE, COLORS.White, Theme.Sizes.Bevel.Faint)
	return track, fill
end

-- The knob: a white block with a lip, a bevel and three ridges to hold it by.
local function buildKnob(track: Frame): Frame
	local gray = THEMES.gray
	local knob = Layers.frame("Knob", track)
	knob.Size = UDim2.new(0, PLACE.Knob, 1, -2 * PLACE.Inset)
	knob.ZIndex = Layers.Z.Sticker
	Layers.corner(knob, PLACE.KnobCorner)
	Layers.paint(knob, gray.Lip)
	Layers.stroke(knob, gray.Outline, OUTLINE)
	local face = Layers.frame("Face", knob)
	face.Size = UDim2.new(1, 0, 1, -PLACE.Lip)
	Layers.corner(face, PLACE.KnobCorner)
	Layers.paint(face, COLORS.TextFill)
	Layers.line(face, OUTLINE, COLORS.White, 0)
	for index = 1, RIDGES do
		local ridge = Layers.frame("Ridge", face)
		ridge.AnchorPoint = Vector2.new(0.5, 0.5)
		ridge.Position = UDim2.new(0.5, (index - (RIDGES + 1) / 2) * RIDGE.Gap, 0.5, 0)
		ridge.Size = UDim2.fromOffset(RIDGE.Width, RIDGE.Height)
		ridge.BackgroundColor3 = gray.Outline
		ridge.BackgroundTransparency = RIDGE.Fade
		ridge.ZIndex = Layers.Z.Text
		Layers.corner(ridge, RIDGE.Width / 2)
	end
	return knob
end

local function buildFlash(track: Frame): Frame
	local flash = Layers.frame("Flash", track)
	flash.BackgroundColor3 = COLORS.White
	flash.ZIndex = Layers.Z.Text
	Layers.corner(flash, PLACE.Corner - OUTLINE)
	return flash
end

local function build(body: Frame, trove: Packages.Trove): Parts
	body.BackgroundTransparency = 0
	local track, fill = buildTrack(body)
	local knob, flash = buildKnob(track), buildFlash(track)
	local function slide(on: boolean): Tween
		return trove:Add(TweenService:Create(knob, PLACE.Slide, { Position = knobPlace(on) }))
	end
	return {
		body = body,
		fill = fill,
		words = { [true] = buildWord(track, true), [false] = buildWord(track, false) },
		knob = knob,
		slides = { [true] = slide(true), [false] = slide(false) },
		flash = flash,
		fade = trove:Add(TweenService:Create(flash, PLACE.Flash, { BackgroundTransparency = 1 })),
	}
end

-- Gives the switch the color and the word of `on`. The knob comes apart, since it slides.
local function show(parts: Parts, on: boolean)
	local theme = if on then THEMES.green else THEMES.gray
	parts.body.BackgroundColor3 = theme.Outline
	parts.fill.Color = theme.Face
	for value, word in parts.words do
		word.front.Visible = value == on
	end
end

-- Creates the switch under `parent` and returns its handle.
function Switch.new(parent: Instance, options: Options): Handle
	local trove = Trove.new()
	local pressable = Layers.pressable("Switch", PLACE.Size, PLACE.Corner)
	local button: ImageButton = trove:Add(pressable.button)
	trove:Add(pressable.ring)
	local parts = build(pressable.body, trove)
	local motion = Motion.bindButton({ instance = button, scale = pressable.scale, trove = trove })
	local isOn = options.on
	parts.knob.Position = knobPlace(isOn)
	show(parts, isOn)

	local function setOn(on: boolean)
		if on == isOn then
			return
		end
		isOn = on
		show(parts, on)
		parts.slides[on]:Play()
		parts.flash.BackgroundTransparency = PLACE.FlashFade
		parts.fade:Play()
	end
	local function activate(inputType: Enum.UserInputType?)
		setOn(not isOn)
		options.onChanged(isOn)
		-- After whoever listens: the click of a tap that brings the sound back is heard.
		motion.tap(inputType)
	end
	Layers.wire(button, trove, {
		hover = motion.hover,
		press = motion.press,
		release = motion.release,
		activate = activate,
	})
	button.Parent = parent

	return table.freeze({
		instance = button,
		setOn = setOn,
		activate = activate,
		hover = motion.hover,
		press = motion.press,
		release = motion.release,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return Switch
