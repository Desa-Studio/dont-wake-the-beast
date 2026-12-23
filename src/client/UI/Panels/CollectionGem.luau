--!strict
-- CollectionGem: the gem of a mutation in the collection panel: a stone of its color with a glint that
-- turns behind it or, while the player does not have it, a hole with a padlock.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Assets = require(script.Parent.Parent.Assets)
local Motion = require(script.Parent.Parent.Motion)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)

local COLORS = Theme.Colors
local GEM = Theme.Collection.Gem
local CENTER = Vector2.new(0.5, 0.5)
local MIDDLE = UDim2.fromScale(0.5, 0.5)

export type Handle = {
	read instance: Frame,
	read setFound: (found: boolean) -> (),
}

local CollectionGem = {}

-- Their color, how large they are for what they turn behind and how much shows through them.
export type Rays = { read color: Color3, read share: number, read fade: number }

-- Rays that turn behind what is in `parent`.
function CollectionGem.rays(parent: Instance, look: Rays, trove: Packages.Trove)
	local rays = Instance.new("ImageLabel")
	rays.Name = "Sunburst"
	rays.BackgroundTransparency = 1
	rays.Image = Assets.Textures.Sunburst
	rays.ImageColor3 = look.color
	rays.ImageTransparency = look.fade
	rays.AnchorPoint = CENTER
	rays.Position = MIDDLE
	rays.Size = UDim2.fromScale(look.share, look.share)
	rays.SizeConstraint = Enum.SizeConstraint.RelativeXX
	rays.Parent = parent
	local stopSpin = Motion.spin(rays)
	trove:Add(function()
		stopSpin()
	end)
end

-- The stone of `mutation`, `size` px with its glint, in a frame that covers `holder`.
local function buildStone(
	holder: Instance,
	mutation: string,
	size: number,
	trove: Packages.Trove
): Frame
	local look = BeastLook.Mutations[mutation]
	local color = if look then look.Accent else COLORS.White
	local found = Layers.frame("Stone", holder)
	local light = color:Lerp(COLORS.White, GEM.Tint)
	CollectionGem.rays(found, { color = light, share = GEM.Glint, fade = GEM.GlintFade }, trove)
	local stone = Layers.frame("Cut", found)
	stone.AnchorPoint = CENTER
	stone.Position = MIDDLE
	stone.Size = UDim2.fromScale(GEM.Stone, GEM.Stone)
	stone.Rotation = GEM.Tilt
	stone.ZIndex = Layers.Z.Icon
	Layers.corner(stone, math.max(1, math.round(size * GEM.Corner)))
	Layers.paint(stone, ColorSequence.new(light, color), GEM.Tilt)
	Layers.stroke(stone, COLORS.StrokeDark, GEM.Stroke)
	local shine = Layers.frame("Shine", stone)
	shine.BackgroundTransparency = 0
	shine.BackgroundColor3 = COLORS.White
	shine.Position = UDim2.fromScale(GEM.Shine, GEM.Shine)
	shine.Size = UDim2.fromScale(GEM.Shine, GEM.Shine)
	Layers.corner(shine, GEM.ShineCorner)
	return found
end

-- The hole of a mutation the player does not have, `size` px, with its padlock.
local function buildHole(holder: Frame, size: number, trove: Packages.Trove): Frame
	local hole = Layers.frame("Hole", holder)
	hole.BackgroundTransparency = GEM.HoleFade
	hole.BackgroundColor3 = COLORS.Track
	Layers.corner(hole, size / 2)
	Layers.stroke(hole, COLORS.TrackLine, GEM.HoleStroke)
	local lock = Icon.new(hole, { name = "Lock", size = math.floor(size * GEM.Lock) })
	Layers.own(trove, lock)
	lock.instance.AnchorPoint = CENTER
	lock.instance.Position = MIDDLE
	return hole
end

-- Creates a stone of `mutation` under `parent`, `size` px, that only shows what its gem looks like.
function CollectionGem.sample(
	parent: Instance,
	mutation: string,
	size: number,
	trove: Packages.Trove
)
	local sample: Frame = trove:Add(buildStone(parent, mutation, size, trove))
	sample.Name = "Sample"
	sample.Size = UDim2.fromOffset(size, size)
end

-- Creates the gem of `mutation` under `parent`, `size` px, as one the player does not have.
function CollectionGem.new(
	parent: Instance,
	mutation: string,
	size: number,
	trove: Packages.Trove
): Handle
	local holder: Frame = trove:Add(Layers.frame(mutation, nil))
	holder.Size = UDim2.fromOffset(size, size)
	local stone = buildStone(holder, mutation, size, trove)
	local hole = buildHole(holder, size, trove)
	stone.Visible = false
	holder.Parent = parent
	return table.freeze({
		instance = holder,
		setFound = function(found: boolean)
			stone.Visible, hole.Visible = found, not found
		end,
	})
end

return CollectionGem
