--!strict
-- Spares: the drawings no pen shows, kept out of the world for the next beast like the one each was: a few of
-- each kind, which Herd names. All the pens share them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PenWalk = require(ReplicatedStorage.Shared.Config.PenWalk)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

-- The drawings of one kind, all of `species`. `blocks` is whether they are of blocks.
type Kind = { read species: string?, read blocks: boolean, read drawings: { Model } }

-- Where they wait: too far from any camera to be animated.
local AWAY = CFrame.new(0, -10000, 0)

local Spares = {}

local kinds: { [string]: Kind } = {}

-- Keeps `drawing`, of the kind `key`, at its whole `size`, or throws it away when there are enough like it.
function Spares.give(key: string, drawing: Model, size: number, species: string?, blocks: boolean)
	local kind = kinds[key]
	if kind == nil then
		kind = { species = species, blocks = blocks, drawings = {} }
		kinds[key] = kind
	end
	if #kind.drawings >= PenWalk.SparesPerKind then
		drawing:Destroy()
		return
	end
	drawing.Parent = nil
	drawing:ScaleTo(size)
	drawing:PivotTo(AWAY)
	table.insert(kind.drawings, drawing)
end

-- A drawing of the kind `key`, which is the caller's from now on, or nil when none is left.
function Spares.take(key: string): Model?
	local kind = kinds[key]
	return if kind then table.remove(kind.drawings) else nil
end

-- Throws away the blocks of the species that are drawn as their creature now.
function Spares.clearBlocks(beastView: ClientContext.BeastViewController)
	for key, kind in kinds do
		if kind.blocks and beastView.isCreature(kind.species) then
			for _, drawing in kind.drawings do
				drawing:Destroy()
			end
			kinds[key] = nil
		end
	end
end

return Spares
