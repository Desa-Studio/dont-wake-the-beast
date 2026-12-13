--!strict
-- ProgressBar: a recessed track with a fill that follows a value from 0 to 1. Its tone says how
-- urgent the value is: calm rests, warn and danger pulse.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Motion = require(script.Parent.Parent.Motion)
local Theme = require(script.Parent.Parent.Theme)
local Layers = require(script.Parent.Layers)

local COLORS = Theme.Colors
local BAR = Theme.Sizes.Bar
local GLOSS = Theme.Sizes.BarGloss
local PULSE = Theme.Sizes.BarPulse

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
	read destroy: () -> (),
}

local ProgressBar = {}

local function buildFill(track: Frame, tone: Theme.Tone): Frame
	local fill = Layers.frame("Fill", nil)
	Layers.corner(fill, BAR.Corner - 1)
	Layers.paint(fill, tone.Fill)
	-- A strip of light along the top makes the fill a tube and not a flat band.
	local gloss = Layers.frame("Gloss", fill)
	gloss.BackgroundTransparency = GLOSS.Fade
	gloss.BackgroundColor3 = COLORS.White
	gloss.Position = UDim2.fromOffset(GLOSS.Inset, GLOSS.Inset)
	gloss.Size = UDim2.new(1, -2 * GLOSS.Inset, GLOSS.Height, 0)
	gloss.ZIndex = Layers.Z.Gloss
	Layers.corner(gloss, GLOSS.Inset)
	fill.Parent = track
	return fill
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

-- Creates the bar under `parent`, full, and returns its handle. Throws for an unknown tone.
function ProgressBar.new(parent: Instance, props: Props): Handle
	local tone = toneOf(props.tone)
	local trove = Trove.new()
	local track: Frame = trove:Add(buildTrack())
	local fill = buildFill(track, tone)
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
	if tone.Pulses then
		local glow = Layers.stroke(fill, COLORS.White, PULSE.Stroke, PULSE.Fade)
		local stopPulse = Motion.pulse(glow)
		trove:Add(function()
			stopPulse()
		end)
	end
	track.Parent = parent

	return table.freeze({
		instance = track,
		setValue = function(value: number)
			fill.Size = UDim2.fromScale(math.clamp(value, 0, 1), 1)
		end,
		setText = function(value: string)
			Layers.write(text, value)
		end,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return ProgressBar
