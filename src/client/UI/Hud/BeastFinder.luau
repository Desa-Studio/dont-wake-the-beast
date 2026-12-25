--!strict
-- BeastFinder: which sleeping beast a player with empty hands would go for next, and whether they already see
-- one (spec 009, F). Only those they could carry home count: with one that is too heavy in front of them
-- they still look for another. Hud/BeastArrow points at it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local HaulRules = require(ReplicatedStorage.Shared.Rules.HaulRules)
local SizeRules = require(ReplicatedStorage.Shared.Rules.SizeRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local OwnHaul = require(script.Parent.Parent.OwnHaul)
local Theme = require(script.Parent.Parent.Theme)

type ClientContext = ClientContext.ClientContext
type NearBeast = ClientContext.NearBeast

local LOOK = Theme.Guide.Finder

-- A beast, how far from the player it is, and how far it counts as.
type Found = { read beast: NearBeast, read away: number, read rank: number }

local BeastFinder = {}

-- Where the player stands, if they are looking for a beast: in a biome, with empty hands, no window open and
-- nothing else that leads them. One in reach has its own button.
function BeastFinder.placeOf(ctx: ClientContext): Vector3?
	local ownPosition = ctx.deps.ownPosition
	local here = if ownPosition then ownPosition() else nil
	if here == nil or WorldLayout.biomeAt(here.Z) == nil then
		return nil
	end
	local isBusy = #ctx.TripControls.cargo() > 0
		or ctx.TutorialView.isLeading()
		or ctx.PanelControls.current() ~= nil
		or ctx.ShopControls.escape() ~= nil
		or ctx.Carry.canCapture()
	return if isBusy then nil else here
end

-- Every sleeping beast this client has, the nearest to `here` first. `kept`, the one that is pointed at now,
-- counts as nearer: between two about as far it does not swap.
local function sorted(ctx: ClientContext, here: Vector3, kept: string?): { Found }
	local all: { Found } = {}
	for _, beast in ctx.BeastView.sleepingNear(math.huge) do
		local away = (beast.position - here).Magnitude
		local rank = if beast.id == kept then away - LOOK.Keep else away
		table.insert(all, { beast = beast, away = away, rank = rank })
	end
	table.sort(all, function(a: Found, b: Found): boolean
		return if a.rank == b.rank then a.beast.id < b.beast.id else a.rank < b.rank
	end)
	return all
end

-- Looks for one from `here`: whether the player sees one, which is on the screen after `isOnScreen` and not
-- too far to tell, and if not the nearest there is.
function BeastFinder.look(
	ctx: ClientContext,
	here: Vector3,
	isOnScreen: (point: Vector3) -> boolean,
	kept: string?
): (boolean, NearBeast?)
	local haul = OwnHaul.of(ctx)
	if haul == nil then
		return false, nil
	end
	local function canCarry(beast: NearBeast): boolean
		local biome = WorldLayout.biomeAt(beast.position.Z)
		if biome == nil or not ctx.BiomeControls.isOpen(biome) then
			return false
		elseif not BeastRegistry.has(beast.species) then
			return false
		end
		local at = { x = beast.position.X, z = beast.position.Z }
		local size = SizeRules.read(beast.size)
		return HaulRules.mark(haul, { species = beast.species, size = size, at = at }) ~= "heavy"
	end
	local nearest: NearBeast? = nil
	for _, found in sorted(ctx, here, kept) do
		local beast = found.beast
		local isSeen = found.away <= LOOK.Seen and isOnScreen(beast.position)
		if (nearest == nil or isSeen) and canCarry(beast) then
			if isSeen then
				return true, nil
			end
			nearest = nearest or beast
		end
	end
	return false, nearest
end

return BeastFinder
