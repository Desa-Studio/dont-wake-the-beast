--!strict
-- BiomeTile: one biome of the path at the foot of the window of the biomes: its view with its name, a
-- padlock over the dark view of a closed one and an outline that beats around the one the player looks
-- at. A press shows it large.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Motion = require(script.Parent.Parent.Motion)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local ThemeWindows = require(script.Parent.Parent.ThemeWindows)

local COLORS = Theme.Colors
local SIZES = Theme.Sizes
local TILE = ThemeWindows.Biome
local VIEWS = Theme.Biomes
local CORNER = SIZES.Bar.Corner

export type Handle = {
	-- Fills the place it is given.
	read instance: ImageButton,
	read update: (isOpen: boolean, isChosen: boolean) -> (),
}

local BiomeTile = {}

-- The view of `biome` under a shade, which shows while it is closed; returns the shade.
local function buildView(body: Frame, biome: string): Frame
	Layers.corner(body, CORNER)
	Layers.paint(body, VIEWS.Scenes[biome] or COLORS.IconTile)
	Layers.stroke(body, COLORS.StrokeDark, SIZES.Slot.Stroke)
	local portrait = Instance.new("ImageLabel")
	portrait.Name = "Portrait"
	portrait.BackgroundTransparency = 1
	portrait.Image = VIEWS.Portraits[biome] or ""
	portrait.ScaleType = Enum.ScaleType.Crop
	portrait.Size = UDim2.fromScale(1, 1)
	Layers.corner(portrait, CORNER)
	portrait.Parent = body
	local shade = Layers.frame("Shade", body)
	shade.BackgroundTransparency = TILE.Shade
	shade.BackgroundColor3 = COLORS.Black
	shade.ZIndex = Layers.Z.Gloss
	Layers.corner(shade, CORNER)
	return shade
end

-- The name of `biome` on a dark band at the foot of `body`.
local function buildName(body: Frame, biome: string, trove: Packages.Trove)
	local band = Layers.frame("Band", body)
	band.AnchorPoint = Vector2.new(0, 1)
	band.Position = UDim2.fromScale(0, 1)
	band.Size = UDim2.new(1, 0, 0, TILE.TileName)
	band.BackgroundTransparency = TILE.NameFade
	band.BackgroundColor3 = COLORS.Slot
	band.ZIndex = Layers.Z.Line
	Layers.corner(band, CORNER)
	local name = Label.new(band, { text = biome, size = "small" })
	Layers.own(trove, name)
	name.instance.AnchorPoint = Vector2.new(0, 0.5)
	name.instance.Position = UDim2.fromScale(0, 0.5)
end

-- Builds the tile of `biome` in `parent`, owned by `trove`; a press calls `onChosen`.
function BiomeTile.new(
	parent: Instance,
	biome: string,
	onChosen: () -> (),
	trove: Packages.Trove
): Handle
	local size = Vector2.new(TILE.Tile, TILE.Tile)
	local pressable = Layers.pressable(`{biome}Tile`, size, CORNER)
	local tile: ImageButton = trove:Add(pressable.button)
	trove:Add(pressable.ring)
	local body = pressable.body
	local shade = buildView(body, biome)
	buildName(body, biome, trove)
	local lock = Icon.new(body, { name = "Lock", size = TILE.TileBadge })
	Layers.own(trove, lock)
	lock.instance.AnchorPoint = Vector2.new(0.5, 0.5)
	lock.instance.Position = UDim2.new(0.5, 0, 0.5, -TILE.TileName / 2)
	lock.instance.ZIndex = Layers.Z.Sticker
	local chosen = Layers.line(body, 0, COLORS.Highlight, 0)
	chosen.Name = "Chosen"
	chosen.Thickness = SIZES.Slot.Stroke
	chosen.Enabled = false
	local pulse: Pulse.Holder = {}
	trove:Add(function()
		Pulse.toggle(pulse, chosen, false)
	end)
	local motion = Motion.bindButton({ instance = tile, scale = pressable.scale, trove = trove })
	Layers.wire(tile, trove, {
		hover = motion.hover,
		press = motion.press,
		release = motion.release,
		activate = function(inputType: Enum.UserInputType?)
			motion.tap(inputType)
			onChosen()
		end,
	})
	tile.Parent = parent
	return table.freeze({
		instance = tile,
		update = function(isOpen: boolean, isChosen: boolean)
			shade.Visible, lock.instance.Visible = not isOpen, not isOpen
			chosen.Enabled = isChosen
			Pulse.toggle(pulse, chosen, isChosen)
		end,
	})
end

return BiomeTile
