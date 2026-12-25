--!strict
-- TrainingPortrait: the square at the left of TrainingGoal with what the player trains for: the beast or, in its
-- place, the next rebirth. The beast stays drawn while the rebirth shows, since they take turns.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local CollectionDrawing = require(script.Parent.Parent.Panels.CollectionDrawing)
local PanelCards = require(script.Parent.Parent.Panels.PanelCards)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)

type ClientContext = ClientContext.ClientContext
type Trove = Packages.Trove

local LOOK = Theme.Hud.Training

-- The square: its color, the frame of the beast with, in a trove of its own, what is drawn in it, and the
-- icon of the rebirth.
export type Portrait = {
	read beast: Frame,
	read rebirth: GuiObject,
	read paint: UIGradient,
	read drawn: Trove,
	drawing: CollectionDrawing.Handle?,
	species: string?,
}

local TrainingPortrait = {}

-- Builds the square in `body`, empty.
function TrainingPortrait.new(body: Frame, trove: Trove): Portrait
	local side = LOOK.Portrait
	local card =
		PanelCards.new(body, "Portrait", UDim2.fromOffset(side, side), Theme.Rarities.Common.Face)
	card.place.AnchorPoint = Vector2.new(0, 0.5)
	card.place.Position = UDim2.new(0, -LOOK.Outset, 0.5, 0)
	card.place.ZIndex = Layers.Z.Sticker
	local beast = Layers.frame("Drawn", card.face)
	beast.ZIndex = Layers.Z.Text
	local icon = Icon.new(card.face, { name = "Rebirth", size = LOOK.Icon })
	Layers.own(trove, icon)
	icon.instance.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.instance.Position = UDim2.fromScale(0.5, 0.5)
	icon.instance.ZIndex = Layers.Z.Text
	icon.instance.Visible = false
	return {
		beast = beast,
		rebirth = icon.instance,
		paint = card.paint,
		drawn = trove:Extend(),
		drawing = nil,
		species = nil,
	}
end

-- Has `portrait` show `species`, or the next rebirth for nil.
function TrainingPortrait.draw(portrait: Portrait, species: string?, ctx: ClientContext)
	portrait.beast.Visible, portrait.rebirth.Visible = species ~= nil, species == nil
	local rarity = if species then BeastRegistry.get(species).rarity else "Legendary"
	portrait.paint.Color = Theme.Rarities[rarity].Face
	if species == nil then
		return
	elseif portrait.species ~= species then
		portrait.species = species
		portrait.drawn:Clean()
		local drawing =
			CollectionDrawing.new(portrait.beast, species, ctx.BeastView, portrait.drawn)
		drawing.setFound(true)
		portrait.drawing = drawing
	elseif portrait.drawing then
		-- The meshes of a creature may come after its blocks.
		portrait.drawing.refresh()
	end
end

return TrainingPortrait
