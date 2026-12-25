--!strict
-- Homeward: which beasts a goal may ask for because the player gets them home: a Legendary that sleeps now and the
-- most common ones of a biome. GoalControls asks for no other.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local Legendary = require(ReplicatedStorage.Shared.Config.Legendary)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local HaulRules = require(ReplicatedStorage.Shared.Rules.HaulRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Goal = require(ReplicatedStorage.Shared.Types.Goal)
local OwnHaul = require(script.Parent.Parent.Parent.UI.OwnHaul)

type ClientContext = ClientContext.ClientContext

local Homeward = {}

-- Whether the player may be sent for a `species` in the middle of the part of `biome` between `from` and `to`.
local function getsHome(
	ctx: ClientContext,
	species: string,
	biome: string,
	from: number,
	to: number
): boolean
	local haul, strip = OwnHaul.next(ctx), WorldLayout.biome(biome)
	if haul == nil or not BeastRegistry.has(species) then
		return false
	end
	local depth = strip.start + (from + to) / 2 * strip.length
	return HaulRules.isWorthSending(haul, { species = species, at = { x = 0, z = -depth } })
end

-- The Legendary that sleeps where the player may go, if they can get it home; nil without one.
function Homeward.legendary(ctx: ClientContext, done: number?): string?
	local waiting = ctx.BiomeControls.legendary()
	if done == nil or done < #Goals.List or waiting == nil then
		return nil
	elseif not ctx.BiomeControls.isOpen(waiting.biome) then
		return nil
	end
	local isWithin = getsHome(ctx, waiting.species, waiting.biome, Legendary.From, Legendary.To)
	return if isWithin then waiting.species else nil
end

-- The open biomes whose most common beasts the player can get home, of those a goal still asks for.
function Homeward.within(ctx: ClientContext, done: number?, tally: Goal.Tally): { string }
	local found: { string } = {}
	if done == nil or done < #Goals.List then
		return found
	end
	for _, goal in Goals.Big do
		local name = goal.Biome
		local isLeft = goal.Kind == "beastOf" and not tally.big[goal.Id]
		if isLeft and name and ctx.BiomeControls.isOpen(name) then
			local band = Biomes[name].Species[1]
			if getsHome(ctx, band.species, name, band.from, band.to) then
				table.insert(found, name)
			end
		end
	end
	return found
end

return Homeward
