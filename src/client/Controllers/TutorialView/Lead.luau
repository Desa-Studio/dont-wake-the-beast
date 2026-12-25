--!strict
-- Lead: where the arrow goes for a player who asks for the way once the tutorial is over: to the nearest
-- sleeping beast that will do, to their own treadmill, to the circle
-- of one of their stands or to a giant.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local Legendary = require(ReplicatedStorage.Shared.Config.Legendary)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local ErrandRules = require(ReplicatedStorage.Shared.Rules.ErrandRules)
local GiantRules = require(ReplicatedStorage.Shared.Rules.GiantRules)
local HaulRules = require(ReplicatedStorage.Shared.Rules.HaulRules)
local SizeRules = require(ReplicatedStorage.Shared.Rules.SizeRules)
local StandRules = require(ReplicatedStorage.Shared.Rules.StandRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Goal = require(ReplicatedStorage.Shared.Types.Goal)
local Tutorial = require(ReplicatedStorage.Shared.Types.Tutorial)
local OwnHaul = require(script.Parent.Parent.Parent.UI.OwnHaul)
local OwnPlot = require(script.Parent.Parent.Parent.UI.OwnPlot)
local Theme = require(script.Parent.Parent.Parent.UI.Theme)

type ClientContext = ClientContext.ClientContext
type Wanted = Tutorial.Wanted

local ARROW = Theme.Guide.Arrow

local Lead = {}

-- How high the tip of the arrow is over a place that is no beast.
Lead.Lift = ARROW.Lift

-- Whether `species` is an Epic. A Legendary counts for the goal but nobody is sent for one: it is too heavy.
local function isEpic(species: string): boolean
	return BeastRegistry.has(species) and BeastRegistry.get(species).rarity == "Epic"
end

local function isLegendary(species: string): boolean
	return BeastRegistry.has(species) and BeastRegistry.get(species).rarity == "Legendary"
end

-- What HaulRules knows `near` by: a large one weighs more than its species.
local function findOf(near: ClientContext.NearBeast): HaulRules.Find
	local at = { x = near.position.X, z = near.position.Z }
	return { species = near.species, size = SizeRules.read(near.size), at = at }
end

-- Whether the player may be sent for `near`: not for one of a species that this client does not know.
local function canSend(ctx: ClientContext, near: ClientContext.NearBeast): boolean
	if not BeastRegistry.has(near.species) then
		return false
	end
	local haul = OwnHaul.of(ctx)
	return haul == nil or HaulRules.isWorthSending(haul, findOf(near))
end

-- Whether its mark says Easy. A Legendary hardly ever does, so one that the player may be sent for will do.
local function isEasy(ctx: ClientContext, near: ClientContext.NearBeast): boolean
	if not BeastRegistry.has(near.species) then
		return false
	elseif isLegendary(near.species) then
		return canSend(ctx, near)
	end
	local haul = OwnHaul.of(ctx)
	return haul == nil or HaulRules.mark(haul, findOf(near)) == "reach"
end

-- Whether `near` is of the rarity and the kind that `wanted` asks for, whatever it weighs.
local function isAsked(near: ClientContext.NearBeast, wanted: Wanted): boolean
	if not BeastRegistry.has(near.species) or isLegendary(near.species) then
		return false
	end
	local rarity = BeastRegistry.get(near.species).rarity
	return (wanted.rarity == nil or ErrandRules.isAtLeast(rarity, wanted.rarity))
		and (not wanted.isMutant or near.mutation ~= nil)
end

-- Whether the beast `near` will do for `wanted`, in a biome the player has open.
local function isWanted(ctx: ClientContext, near: ClientContext.NearBeast, wanted: Wanted): boolean
	local biome = WorldLayout.biomeAt(near.position.Z)
	if biome == nil or not ctx.BiomeControls.isOpen(biome) then
		return false
	elseif wanted.biome and biome ~= wanted.biome then
		return false
	end
	if wanted.species then
		return near.species == wanted.species and isEasy(ctx, near)
	elseif wanted.rarity or wanted.isMutant then
		return isAsked(near, wanted) and isEasy(ctx, near)
	elseif wanted.biome then
		return not isLegendary(near.species) and canSend(ctx, near)
	end
	return if wanted.isEpic then isEpic(near.species) else canSend(ctx, near)
end

-- Whether `species` is the one that is wanted, or the first that is rare enough.
local function isNamed(species: string, wanted: Wanted): boolean
	if wanted.species then
		return species == wanted.species
	elseif wanted.rarity then
		return ErrandRules.isAtLeast(BeastRegistry.get(species).rarity, wanted.rarity)
	end
	return wanted.isEpic == true and isEpic(species)
end

-- How far into the world the beasts that are wanted start while none is in sight: where the one that is
-- named sleeps, or the near edge of the biome.
local function depthOf(wanted: Wanted): number
	local species = wanted.species
	local home = if species then BeastRegistry.get(species).biome else nil
	local name = wanted.biome or home or WorldLayout.biomes()[1]
	local strip = WorldLayout.biome(name)
	if species and isLegendary(species) then
		return strip.start + (Legendary.From + Legendary.To) / 2 * strip.length
	end
	for _, band in Biomes[name].Species do
		if isNamed(band.species, wanted) then
			return strip.start + (band.from + band.to) / 2 * strip.length
		end
	end
	return strip.start
end

local function positionOf(ctx: ClientContext): Vector3
	local ownPosition = ctx.deps.ownPosition
	return (if ownPosition then ownPosition() else nil) or Vector3.zero
end

-- The nearest of those beasts that sleeps; nil while none is in sight: one that is far is not on this client.
function Lead.nearestBeast(ctx: ClientContext, wanted: Wanted): ClientContext.NearBeast?
	local here = positionOf(ctx)
	local best: ClientContext.NearBeast?, bestDistance = nil, math.huge
	for _, near in ctx.BeastView.sleepingNear(math.huge) do
		local distance = (near.position - here).Magnitude
		if distance < bestDistance and isWanted(ctx, near, wanted) then
			best, bestDistance = near, distance
		end
	end
	return best
end

-- Where the arrow points for `best`, the nearest of those that are wanted, or, while there is none, where they
-- start.
function Lead.beastPlace(best: ClientContext.NearBeast?, wanted: Wanted): Vector3
	if best then
		return Vector3.new(best.position.X, ARROW.BeastLift, best.position.Z)
	end
	-- The biomes lie towards the smaller z.
	return Vector3.new(0, ARROW.BeastLift, -depthOf(wanted))
end

-- Where `place` is for the player now; nil while they have no plot.
function Lead.find(ctx: ClientContext, place: Goal.Place, wanted: Wanted): Vector3?
	if place == "Beast" then
		return Lead.beastPlace(Lead.nearestBeast(ctx, wanted), wanted)
	elseif place == "Giant" then
		local spot = GiantRules.nearestSpot(wanted.giant or Goals.Visits[1], positionOf(ctx))
		return Vector3.new(spot.X, ARROW.Lift, spot.Y)
	end
	local layout, plot = OwnPlot.layout(ctx), ctx.ClientState.get("plot")
	if layout == nil or type(plot) ~= "number" then
		return nil
	elseif place == "Treadmill" then
		return Vector3.new(layout.treadmill.x, ARROW.Lift, layout.treadmill.z)
	elseif place == "Plate" then
		return Vector3.new(layout.plate.center.x, ARROW.Lift, layout.plate.center.z)
	end
	local spot = StandRules.spot(plot, place)
	return if spot then Vector3.new(spot.center.x, ARROW.Lift, spot.center.z) else nil
end

return Lead
