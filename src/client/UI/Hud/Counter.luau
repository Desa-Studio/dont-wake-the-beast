--!strict
-- Counter: what the coins and the Speed of the HUD are made of: an icon and a number with an outline,
-- without a panel, so the world shows round them; a soft shade that fades out keeps them apart from a
-- sign behind. At the left edge the number follows its icon; in the
-- right corner of a phone the icon is at the edge and the number grows away from it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Format = require(ReplicatedStorage.Shared.Infra.Format)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local HudLayout = require(script.Parent.HudLayout)

local PLACE = Theme.Hud.Counter
-- From here on a number is shortened: with all its digits it would be wider than its place.
local SHORT_FROM = 1e7

export type Props = {
	-- A key of Assets.Icons, and the name of its sticker.
	read icon: string,
	read name: string,
	read tint: Color3,
	read fill: ColorSequence,
	-- How many counters go over it.
	read above: number,
}

export type Handle = {
	-- The scale of the icon, for a pulse, and the number.
	read scale: UIScale,
	read amount: Label.Handle,
}

local Counter = {}

-- Writes `value` as a counter does: with all its digits while they fit.
function Counter.write(value: number): string
	local whole = math.floor(value)
	return if whole < SHORT_FROM then Format.thousands(whole) else Format.short(whole)
end

-- The shade behind a counter, darkest at its icon; returns what fades it.
local function buildShade(root: Frame): UIGradient
	local shade = Layers.frame("Shade", root)
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundTransparency = 0
	shade.BackgroundColor3 = Theme.Colors.StrokeDark
	Layers.corner(shade, PLACE.ShadeCorner)
	local fade = Instance.new("UIGradient")
	fade.Transparency = PLACE.Shade
	fade.Parent = shade
	return fade
end

-- Builds a counter in `root`, a piece of `layer`, the root of the HUD, and keeps it in its place.
function Counter.new(root: Frame, layer: Instance, props: Props, trove: Packages.Trove): Handle
	local fade = buildShade(root)
	local sticker = Icon.new(root, { name = props.icon, size = PLACE.Icon, tint = props.tint })
	Layers.own(trove, sticker)
	sticker.instance.Name = props.name
	sticker.instance.AnchorPoint = Vector2.new(0.5, 0.5)
	sticker.instance.Rotation = PLACE.Tilt
	sticker.instance.ZIndex = Layers.Z.Sticker
	local scale = Instance.new("UIScale")
	scale.Name = "Scale"
	scale.Parent = sticker.instance
	local amount = Label.new(root, { text = "", size = "body", fill = props.fill })
	Layers.own(trove, amount)
	amount.instance.Name = "Amount"
	amount.instance.Size = UDim2.new(1, -(PLACE.Icon + PLACE.Gap), 1, 0)
	HudLayout.follow(layer, trove, function(compact: boolean)
		HudLayout.placeCounter(root, layer, props.above)
		fade.Rotation = if compact then 180 else 0
		local middle = PLACE.Icon / 2
		sticker.instance.Position = if compact
			then UDim2.new(1, -middle, 0.5, 0)
			else UDim2.new(0, middle, 0.5, 0)
		amount.instance.Position =
			UDim2.fromOffset(if compact then 0 else PLACE.Icon + PLACE.Gap, 0)
		amount.setAlign(if compact then "right" else "left")
	end)
	return table.freeze({ scale = scale, amount = amount })
end

return Counter
