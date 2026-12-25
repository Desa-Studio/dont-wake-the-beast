--!strict
-- ProgressBar: a recessed track with a fill that follows a value from 0 to 1. Its tone says how
-- urgent the value is: calm rests, warn and danger pulse. Its text may shout for a moment.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Motion = require(script.Parent.Parent.Motion)
local Theme = require(script.Parent.Parent.Theme)
local Layers = require(script.Parent.Layers)

local COLORS = Theme.Colors
local BAR = Theme.Sizes.Bar
local GLOSS = Theme.Sizes.BarGloss
local PULSE = Theme.Sizes.BarPulse
local SHOUT = Theme.Sizes.BarShout

export type Tone = "calm" | "warn" | "danger"

export type Props = {
	read tone: Tone,
}

export type Handle = {
	read instance: Frame,
	-- Moves the fill; a value outside 0..1 is brought inside.
	read setValue: (value: number) -> (),
	-- The text over the bar; empty by default.
	read setText: (text: string) -> (),
	-- Paints the fill in another tone and starts or stops its pulse, without new instances.
	read setTone: (tone: Tone) -> (),
	-- Has the text pop, large and in the colors of a hit, each time it is told to; false brings it back.
	read shout: (isShouting: boolean) -> (),
	read destroy: () -> (),
}

local ProgressBar = {}

-- The fill and its gradient, which a change of tone repaints.
local function buildFill(track: Frame, tone: Theme.Tone): (Frame, UIGradient)
	local fill = Layers.frame("Fill", nil)
	Layers.corner(fill, BAR.Corner - 1)
	local gradient = Layers.paint(fill, tone.Fill)
	-- A strip of light along the top makes the fill a tube and not a flat band.
	local gloss = Layers.frame("Gloss", fill)
	gloss.BackgroundTransparency = GLOSS.Fade
	gloss.BackgroundColor3 = COLORS.White
	gloss.Position = UDim2.fromOffset(GLOSS.Inset, GLOSS.Inset)
	gloss.Size = UDim2.new(1, -2 * GLOSS.Inset, GLOSS.Height, 0)
	gloss.ZIndex = Layers.Z.Gloss
	Layers.corner(gloss, GLOSS.Inset)
	fill.Parent = track
	return fill, gradient
end

local function buildTrack(): Frame
	local track = Layers.frame("ProgressBar", nil)
	track.BackgroundTransparency = 0
	track.BackgroundColor3 = COLORS.Track
	track.ClipsDescendants = true
	track.Size = UDim2.fromOffset(BAR.Size.X, BAR.Size.Y)
	Layers.corner(track, BAR.Corner)
	Layers.stroke(track, COLORS.TrackStroke, BAR.Stroke)
	return track
end

local function toneOf(name: string): Theme.Tone
	local tone = Theme.Colors.Tones[name]
	if tone == nil then
		error(`ProgressBar: unknown tone "{name}"`, 3)
	end
	return tone
end

-- The glow around the fill of a tone that asks for attention. It is built with every bar and
-- shown only while it pulses, so a change of tone makes nothing.
type Glow = { stroke: UIStroke, stop: (() -> ())? }

local function setGlow(glow: Glow, pulses: boolean)
	glow.stroke.Enabled = pulses
	if pulses and glow.stop == nil then
		glow.stop = Motion.pulse(glow.stroke)
	elseif not pulses and glow.stop then
		local stop = glow.stop
		glow.stop = nil
		stop()
	end
end

-- What makes `text` shout or brings it back, and `trove` ends.
local function shouter(text: Layers.Text, trove: Packages.Trove): (isShouting: boolean) -> ()
	text.box.AnchorPoint = Vector2.new(0.5, 0.5)
	text.box.Position = UDim2.fromScale(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Name = "Shout"
	scale.Parent = text.box
	local pop: Tween =
		trove:Add(TweenService:Create(scale, Theme.Motion.ToastIn, { Scale = SHOUT.To }))
	return function(isShouting: boolean)
		Layers.tint(text, if isShouting then SHOUT.Outline else COLORS.StrokeDark)
		text.front.TextColor3 = if isShouting then SHOUT.Face else COLORS.White
		if isShouting then
			scale.Scale = SHOUT.From
			pop:Play()
		else
			pop:Cancel()
			scale.Scale = 1
		end
	end
end

-- Creates the bar under `parent`, full, and returns its handle. Throws for an unknown tone.
function ProgressBar.new(parent: Instance, props: Props): Handle
	local tone = toneOf(props.tone)
	local trove = Trove.new()
	local track: Frame = trove:Add(buildTrack())
	local fill, gradient = buildFill(track, tone)
	Layers.line(track, Theme.Sizes.Bevel.Inset, COLORS.TrackLine, BAR.LineFade)
	local text = Layers.text(track, {
		name = "Text",
		text = "",
		font = Theme.Fonts.Heavy,
		size = Theme.Sizes.Text.body.Size,
		stroke = Theme.Sizes.Text.small.Stroke,
		tint = COLORS.StrokeDark,
		extruded = false,
	})
	local glow: Glow = { stroke = Layers.stroke(fill, COLORS.White, PULSE.Stroke, PULSE.Fade) }
	setGlow(glow, tone.Pulses)
	trove:Add(function()
		setGlow(glow, false)
	end)
	local shout = shouter(text, trove)
	track.Parent = parent

	return table.freeze({
		instance = track,
		setValue = function(value: number)
			fill.Size = UDim2.fromScale(math.clamp(value, 0, 1), 1)
		end,
		setText = function(value: string)
			Layers.write(text, value)
		end,
		setTone = function(name: Tone)
			local chosen = toneOf(name)
			gradient.Color = chosen.Fill
			setGlow(glow, chosen.Pulses)
		end,
		shout = shout,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return ProgressBar
