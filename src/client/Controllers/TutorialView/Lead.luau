--!strict
-- Lead: where the arrow goes for a player who asks for the way once the tutorial is over: to the nearest
-- sleeping beast that will do, to their own treadmill or to the circle of one of their stands.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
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

-- Whether `species` is an Epic. A Legendary counts for the goal but nobody is sent for one: it is too heavy.
local function isEpic(species: string): boolean
	return BeastRegistry.has(species) and BeastRegistry.get(species).rarity == "Epic"
end

-- Whether the mark over `near` says Easy: a large one weighs more than its species.
local function isEasy(ctx: ClientContext, near: ClientContext.NearBeast): boolean
	local haul = OwnHaul.of(ctx)
	local at = { x = near.position.X, z = near.position.Z }
	local find = { species = near.species, size = SizeRules.read(near.size), at = at }
	return haul == nil or HaulRules.mark(haul, find) == "reach"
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
	end
	return not wanted.isEpic or isEpic(near.species)
end

-- Whether `species` is the one that is wanted, or the Epic.
local function isNamed(species: string, wanted: Wanted): boolean
	return if wanted.species
		then species == wanted.species
		else wanted.isEpic == true and isEpic(species)
end

-- How far into the world the beasts that are wanted start while none is in sight: where the one that is
-- named sleeps, or the near edge of the biome.
local function depthOf(wanted: Wanted): number
	local species = wanted.species
	local home = if species then BeastRegistry.get(species).biome else nil
	local name = wanted.biome or home or WorldLayout.biomes()[1]
	local strip = WorldLayout.biome(name)
	for _, band in Biomes[name].Species do
		if isNamed(band.species, wanted) then
			return strip.start + (band.from + band.to) / 2 * strip.length
		end
	end
	return strip.start
end

-- Where the nearest of those beasts sleeps, or where they start while none is in sight: one that is far is
-- not on this client.
local function beast(ctx: ClientContext, wanted: Wanted): Vector3
	local ownPosition = ctx.deps.ownPosition
	local here = (if ownPosition then ownPosition() else nil) or Vector3.zero
	local best: Vector3?, bestDistance = nil, math.huge
	for _, near in ctx.BeastView.sleepingNear(math.huge) do
		local distance = (near.position - here).Magnitude
		if distance < bestDistance and isWanted(ctx, near, wanted) then
			best, bestDistance = near.position, distance
		end
	end
	if best then
		return Vector3.new(best.X, ARROW.BeastLift, best.Z)
	end
	-- The biomes lie towards the smaller z.
	return Vector3.new(0, ARROW.BeastLift, -depthOf(wanted))
end

-- Where `place` is for the player now; nil while they have no plot.
function Lead.find(ctx: ClientContext, place: Goal.Place, wanted: Wanted): Vector3?
	if place == "Beast" then
		return beast(ctx, wanted)
	end
	local layout, plot = OwnPlot.layout(ctx), ctx.ClientState.get("plot")
	if layout == nil or type(plot) ~= "number" then
		return nil
	elseif place == "Treadmill" then
		return Vector3.new(layout.treadmill.x, ARROW.Lift, layout.treadmill.z)
	end
	local spot = StandRules.spot(plot, place)
	return if spot then Vector3.new(spot.center.x, ARROW.Lift, spot.center.z) else nil
end

return Lead
