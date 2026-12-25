--!strict
-- BeastFinder: which sleeping beast a player with empty hands would go for next, and whether they already see
-- one (spec 009, F). Only those the game may send them for count: with one that is too heavy in front of
-- them they still look for another. Hud/BeastArrow points at it.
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
		-- Its bar has an arrow of its own.
		or ctx.GiantControls.calls()
		or ctx.Carry.canCapture()
	return if isBusy then nil else here
end

-- Whether a loose beast the player may catch is in sight from `here`: they are after that one.
local function seesLoose(
	ctx: ClientContext,
	here: Vector3,
	isOnScreen: (point: Vector3) -> boolean
): boolean
	for _, body in ctx.BeastView.catchable() do
		if (body.Position - here).Magnitude <= LOOK.Seen and isOnScreen(body.Position) then
			return true
		end
	end
	return false
end

-- Whether a player whose way home is `haul` may be sent for `beast`, in a biome they have open. Not one that has
-- just heard them, which the server refuses for a while.
local function canCarry(ctx: ClientContext, haul: HaulRules.Haul, beast: NearBeast): boolean
	local biome = WorldLayout.biomeAt(beast.position.Z)
	if biome == nil or not ctx.BiomeControls.isOpen(biome) then
		return false
	elseif not BeastRegistry.has(beast.species) or ctx.BeastView.hasHeard(beast.body) then
		return false
	end
	local at = { x = beast.position.X, z = beast.position.Z }
	local size = SizeRules.read(beast.size)
	return HaulRules.isWorthSending(haul, { species = beast.species, size = size, at = at })
end

-- Whether the goal in course is to bring one with a mutation.
local function wantsMutant(ctx: ClientContext): boolean
	local view = ctx.GoalControls.view()
	return view ~= nil and view.goal.Kind == "mutant" and not view.isMet
end

-- Looks for one from `here`: whether the player sees one, which is on the screen after `isOnScreen` and not
-- too far to tell, and if not the nearest there is. `kept`, the one that is pointed at now, counts as nearer:
-- between two about as far it does not swap. While the goal is one with a mutation, only those count, if there
-- is any they could carry.
function BeastFinder.look(
	ctx: ClientContext,
	here: Vector3,
	isOnScreen: (point: Vector3) -> boolean,
	kept: string?
): (boolean, NearBeast?)
	local haul = OwnHaul.of(ctx)
	if haul == nil then
		return false, nil
	elseif seesLoose(ctx, here, isOnScreen) then
		return true, nil
	end
	local all = ctx.BeastView.sleepingNear(math.huge)
	local function search(isMutant: boolean): (boolean, NearBeast?)
		local nearest: NearBeast?, least = nil, math.huge
		for _, beast in all do
			if isMutant and beast.mutation == nil then
				continue
			end
			local away = (beast.position - here).Magnitude
			local rank = if beast.id == kept then away - LOOK.Keep else away
			local isSeen = away <= LOOK.Seen and isOnScreen(beast.position)
			-- What it weighs is the dear part: only for one that would change the answer.
			if (isSeen or rank < least) and canCarry(ctx, haul, beast) then
				if isSeen then
					return true, nil
				end
				nearest, least = beast, rank
			end
		end
		return false, nearest
	end
	if wantsMutant(ctx) then
		local isSeen, nearest = search(true)
		if isSeen or nearest then
			return isSeen, nearest
		end
	end
	return search(false)
end

return BeastFinder
