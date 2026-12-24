--!strict
-- BigText: a short sentence with a thick outline and no panel, which pops in and pulses: what the HUD
-- says large for a moment (the step of the tutorial, the order of a beast about to wake up, the name of
-- a biome).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Motion = require(script.Parent.Parent.Motion)
local Theme = require(script.Parent.Parent.Theme)
local Layers = require(script.Parent.Layers)

local TIMING = Theme.Motion
local CENTER = Vector2.new(0.5, 0.5)
-- The share of its place it takes at rest: a pulse takes the rest, and never what is beside it.
local AT_REST = 1 / (1 + TIMING.Pulse.Scale)

export type Props = {
	read name: string,
	-- The largest size of its letters and the thickness of their outline, in reference px.
	read size: number,
	read stroke: number,
	-- The colors of the letters, top to bottom, and that of the outline.
	read fill: ColorSequence,
	read tint: Color3,
}

export type Handle = {
	-- Covers its parent and takes no input.
	read instance: Frame,
	-- Writes `text`, popping in, and pulses until it is hidden; nil hides it.
	read say: (text: string?) -> (),
	-- Writes a text that changes a little, without a pop.
	read update: (text: string) -> (),
	-- Draws it so many times as big in the same place.
	read grow: (times: number) -> (),
	read destroy: () -> (),
}

local BigText = {}

-- A frame named `name` in the middle of `parent`, and the scale of what is in it.
local function scaled(name: string, parent: Instance): (Frame, UIScale)
	local frame = Layers.frame(name, parent)
	frame.AnchorPoint = CENTER
	frame.Position = UDim2.fromScale(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Name = "Scale"
	scale.Parent = frame
	return frame, scale
end

-- The letters, in `parent`.
local function write(parent: Frame, props: Props): Layers.Text
	return Layers.text(parent, {
		name = "Text",
		text = "",
		font = Theme.Fonts.Heavy,
		size = props.size,
		stroke = props.stroke,
		tint = props.tint,
		extruded = true,
		fill = props.fill,
	})
end

-- Creates the sentence under `parent`, hidden, and returns its handle.
function BigText.new(parent: Instance, props: Props): Handle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(props.name, nil))
	root.Visible = false
	-- Each scale has one owner: the size of the layer, the pulse and the entrance.
	local grower, growth = scaled("Grower", root)
	local beat, pulse = scaled("Beat", grower)
	local body, pop = scaled("Body", beat)
	pop.Name = "Pop"
	body.Size = UDim2.fromScale(AT_REST, 1)
	local text = write(body, props)
	local popIn: Tween = trove:Add(TweenService:Create(pop, TIMING.ToastIn, { Scale = 1 }))
	local stopPulse: (() -> ())? = nil
	local function rest()
		if stopPulse then
			stopPulse()
			stopPulse = nil
		end
	end
	trove:Add(rest)
	root.Parent = parent
	return table.freeze({
		instance = root,
		say = function(value: string?)
			root.Visible = value ~= nil
			if value == nil then
				rest()
				return
			end
			Layers.write(text, value)
			pop.Scale = TIMING.Toast.InScale
			popIn:Play()
			stopPulse = stopPulse or Motion.pulse(pulse)
		end,
		update = function(value: string)
			Layers.write(text, value)
		end,
		grow = function(times: number)
			growth.Scale = times
			grower.Size = UDim2.fromScale(1 / times, 1 / times)
		end,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return BigText
