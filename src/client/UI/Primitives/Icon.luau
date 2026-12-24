--!strict
-- Icon: a square picture named in Assets. While its image is not uploaded it shows the figure Glyph
-- has for it or a tile with the first letter of its name, so a screen is readable before the art
-- exists.
local Assets = require(script.Parent.Parent.Assets)
local Theme = require(script.Parent.Parent.Theme)
local Glyph = require(script.Parent.Glyph)
local Layers = require(script.Parent.Layers)

local COLORS = Theme.Colors
local TILE = Theme.Sizes.IconTile

export type Props = {
	-- A key of Assets.Icons.
	read name: string,
	-- The side of the square, in pixels.
	read size: number,
	-- What colours its picture, which is white; as it is when absent.
	read tint: Color3?,
}

export type Handle = {
	read instance: Frame,
	read destroy: () -> (),
}

local Icon = {}

local function buildTile(parent: Frame, props: Props)
	local tile = Layers.frame("Tile", nil)
	Layers.corner(tile, props.size * TILE.Corner)
	Layers.paint(tile, COLORS.IconTile)
	Layers.stroke(tile, COLORS.StrokeDark, TILE.Stroke)
	local letter = Layers.text(tile, {
		name = "Letter",
		text = string.upper(string.sub(props.name, 1, 1)),
		font = Theme.Fonts.Heavy,
		size = props.size * TILE.Letter,
		stroke = TILE.Stroke,
		tint = COLORS.StrokeDark,
		extruded = false,
	})
	letter.box.AnchorPoint = Vector2.new(0.5, 0.5)
	letter.box.Position = UDim2.fromScale(0.5, 0.5)
	letter.box.Size = UDim2.fromScale(TILE.Letter, TILE.Letter)
	tile.Parent = parent
end

-- Creates the icon under `parent` and returns its handle. Throws for a name Assets does not have.
function Icon.new(parent: Instance, props: Props): Handle
	local id = Assets.Icons[props.name]
	if id == nil then
		error(`Icon: unknown icon "{props.name}"`, 2)
	end
	local frame = Layers.frame("Icon", nil)
	frame.Size = UDim2.fromOffset(props.size, props.size)

	local image = Instance.new("ImageLabel")
	image.Name = "Image"
	image.BackgroundTransparency = 1
	image.Image = id
	image.ScaleType = Enum.ScaleType.Fit
	image.ImageColor3 = props.tint or COLORS.White
	image.Size = UDim2.fromScale(1, 1)
	image.Parent = frame
	if id == "" and not Glyph.draw(frame, props.name, props.size) then
		buildTile(frame, props)
	end
	frame.Parent = parent

	return table.freeze({
		instance = frame,
		destroy = function()
			frame:Destroy()
		end,
	})
end

return Icon
