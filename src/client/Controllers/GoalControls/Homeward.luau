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

-- Whether the player may be sent for a `species` of `biome` that sleeps at `place`, or, when that is nil, in the
-- middle of the part between `from` and `to`.
local function getsHome(
	ctx: ClientContext,
	species: string,
	biome: string,
	band: { read from: number, read to: number },
	place: WorldLayout.Point?
): boolean
	local haul, strip = OwnHaul.next(ctx), WorldLayout.biome(biome)
	if haul == nil or not BeastRegistry.has(species) then
		return false
	end
	local depth = strip.start + (band.from + band.to) / 2 * strip.length
	local at = place or { x = 0, z = -depth }
	return HaulRules.isWorthSending(haul, { species = species, at = at })
end

-- The Legendary that sleeps where the player may go, if they can get it home; nil without one.
function Homeward.legendary(ctx: ClientContext, done: number?): string?
	local waiting = ctx.BiomeControls.legendary()
	if done == nil or done < #Goals.List or waiting == nil then
		return nil
	elseif not ctx.BiomeControls.isOpen(waiting.biome) then
		return nil
	end
	local band = { from = Legendary.From, to = Legendary.To }
	local isWithin = getsHome(ctx, waiting.species, waiting.biome, band, waiting.at)
	return if isWithin then waiting.species else nil
end

-- Whether the Legendary that waits is still the one that sleeps at `at`; false without a place.
function Homeward.isStill(ctx: ClientContext, at: WorldLayout.Point?): boolean
	local waiting = ctx.BiomeControls.legendary()
	local now = if waiting then waiting.at else nil
	return at ~= nil and now ~= nil and now.x == at.x and now.z == at.z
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
			if getsHome(ctx, band.species, name, band, nil) then
				table.insert(found, name)
			end
		end
	end
	return found
end

return Homeward
