--!strict
-- Pill: a label of something that stands on a plot: a pill with studs, its icon as a tilted sticker and a
-- text, over what it hangs from. Of the measures of UI/World/PlotLabels, for who draws in the world.
local Client = script.Parent.Parent.Parent
local Icon = require(Client.UI.Primitives.Icon)
local Layers = require(Client.UI.Primitives.Layers)
local Theme = require(Client.UI.Theme)

export type Spec = {
	read name: string,
	read icon: string,
	-- How wide it is and how tall, before `scale`.
	read size: Vector2,
	read scale: number,
	-- From how many studs of the camera it shows.
	read reach: number,
	read colors: ColorSequence,
}

export type Pill = {
	read gui: BillboardGui,
	read write: (text: string) -> (),
	read paint: (colors: ColorSequence) -> (),
	read destroy: () -> (),
}

local PLACE = Theme.Guide.Plot

local Pill = {}

-- What a label hangs from, at `at`, which nobody sees or bumps into.
function Pill.anchor(name: string, at: CFrame): Part
	local anchor = Instance.new("Part")
	anchor.Name = name
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.CastShadow = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.CFrame = at
	return anchor
end

-- Puts `icon` in its corner of `body` and an empty text beside it.
local function fill(body: Frame, icon: GuiObject): Layers.Text
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.new(0, PLACE.Padding / 2, 0.5, 0)
	icon.Rotation = PLACE.Tilt
	icon.ZIndex = Layers.Z.Sticker
	local text = Layers.text(body, {
		name = "Text",
		text = "",
		font = Theme.Fonts.Hud,
		size = PLACE.Text,
		stroke = PLACE.TextStroke,
		tint = Theme.Colors.StrokeDark,
		extruded = true,
	})
	local left = PLACE.Icon + PLACE.Padding
	text.box.Position = UDim2.fromOffset(left, 0)
	text.box.Size = UDim2.new(1, -(left + PLACE.Padding), 1, 0)
	return text
end

-- The pill `spec` says, without text, over `adornee` and in it.
function Pill.new(spec: Spec, adornee: BasePart): Pill
	local gui = Instance.new("BillboardGui")
	gui.Name = spec.name
	gui.LightInfluence = 0
	gui.MaxDistance = spec.reach
	gui.Size = UDim2.fromOffset(spec.size.X * spec.scale, spec.size.Y * spec.scale)
	gui.Adornee = adornee
	local body = Layers.frame("Body", gui)
	body.AnchorPoint = Vector2.new(0.5, 0.5)
	body.Position = UDim2.fromScale(0.5, 0.5)
	body.Size = UDim2.fromOffset(spec.size.X, spec.size.Y)
	local scale = Instance.new("UIScale")
	scale.Scale = spec.scale
	scale.Parent = body
	Layers.corner(body, PLACE.Corner)
	local face = Layers.paint(body, spec.colors)
	Layers.stroke(body, Theme.Colors.StrokeDark, PLACE.Stroke)
	Layers.studs(body, true)
	Layers.line(body, Theme.Sizes.Bevel.Inset, Theme.Colors.White, Theme.Sizes.Bevel.Fade)
	local icon = Icon.new(body, { name = spec.icon, size = PLACE.Icon })
	local text = fill(body, icon.instance)
	gui.Parent = adornee
	return {
		gui = gui,
		write = function(words: string)
			Layers.write(text, words)
		end,
		paint = function(colors: ColorSequence)
			face.Color = colors
		end,
		destroy = function()
			icon.destroy()
			gui:Destroy()
		end,
	}
end

return Pill
