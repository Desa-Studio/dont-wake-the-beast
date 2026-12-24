--!strict
-- Bodies: how much room the drawing of a beast takes in a pen, whatever it does there: its box standing
-- and asleep, of the biggest of its mutations, or that of its blocks. PenView/Herd shares the pen out with
-- it (Rules/PenLayoutRules).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local PenWalk = require(ReplicatedStorage.Shared.Config.PenWalk)
local BlockParts = require(ReplicatedStorage.Shared.Infra.BlockParts)
local PenLayoutRules = require(ReplicatedStorage.Shared.Rules.PenLayoutRules)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)

-- What the blocks of a mutation add on each side: its band.
local BAND = BeastLook.MutationBand.Thickness

export type Creatures = { [string]: Creature.Creature }

-- The room of a species at its normal size: half its width, and how far it reaches ahead of its pivot and
-- behind it.
type Reach = { wide: number, ahead: number, behind: number }

local Bodies = {}

-- The reach of each species, by the table of creatures it was worked out with.
local kept: { [Creatures]: { [string]: Reach } } = {}

local function add(reach: Reach, offset: Vector3, size: Vector3)
	reach.wide = math.max(reach.wide, math.abs(offset.X) + size.X / 2)
	reach.ahead = math.max(reach.ahead, size.Z / 2 - offset.Z)
	reach.behind = math.max(reach.behind, size.Z / 2 + offset.Z)
end

-- Adds to `reach` what a creature or one of its variants takes, standing and asleep.
local function addDress(reach: Reach, dress: Creature.Creature | Creature.Variant)
	add(reach, dress.FarStandOffset, dress.FarStandSize)
	add(reach, dress.FarSleepOffset, dress.FarSleepSize)
	if dress.Asleep then
		add(reach, dress.Asleep.Offset, dress.Asleep.Size)
	end
end

local function reachOf(species: string, creatures: Creatures): Reach
	local reach: Reach = { wide = 0, ahead = 0, behind = 0 }
	local creature = creatures[species]
	if creature then
		addDress(reach, creature)
		for _, variant in creature.Variants or {} do
			addDress(reach, variant)
		end
		return reach
	end
	local look = BeastLook.Species[species]
	for _, block in if look then look.Blocks else BeastLook.Blocks do
		local turn, half = BlockParts.frameOf(block), block.Size / 2
		local x, y, z = turn.XVector * half.X, turn.YVector * half.Y, turn.ZVector * half.Z
		add(reach, block.Offset, 2 * (x:Abs() + y:Abs() + z:Abs()))
	end
	reach.wide += BAND
	return reach
end

-- Returns the room a beast of `species` and `size` on the spot `slot` takes, drawn as those of `creatures`
-- have it, and how many times its size it is drawn in a pen: 1 but for a giant.
function Bodies.of(
	slot: number,
	species: string?,
	size: string?,
	creatures: Creatures
): (PenLayoutRules.Body, number)
	local known = kept[creatures] or {}
	kept[creatures] = known
	local name = species or ""
	local reach = known[name] or reachOf(name, creatures)
	known[name] = reach
	local grown = CreatureView.Sizes[size or ""] or 1
	local wide, long = 2 * reach.wide * grown, (reach.ahead + reach.behind) * grown
	local shrink = math.min(1, PenWalk.MostWide / wide, PenWalk.MostLong / long)
	return {
		slot = slot,
		wide = wide * shrink,
		long = long * shrink,
		back = (reach.behind - reach.ahead) / 2 * grown * shrink,
	},
		shrink
end

return Bodies
