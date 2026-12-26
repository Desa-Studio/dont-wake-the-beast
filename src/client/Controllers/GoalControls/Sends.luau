--!strict
-- Sends: where what the line asks for is done now, for the arrow that comes by itself and for who trains (spec 012, BK).
-- What cannot be done yet, as a rebirth without its Speed or an upgrade without the coins, sends nobody.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Goal = require(ReplicatedStorage.Shared.Types.Goal)
local Tutorial = require(ReplicatedStorage.Shared.Types.Tutorial)
local Homeward = require(script.Parent.Homeward)
local Way = require(script.Parent.Way)

type ClientContext = ClientContext.ClientContext
type Sending = Tutorial.Sending

-- The goals that are paid with coins: what the HUD counts of them.
local PAID: { [Goal.Kind]: boolean } = { biome = true, cart = true }
table.freeze(PAID)

local Sends = {}

-- Where the beast that `view` has near for the player sleeps; nil without one.
function Sends.beastAt(ctx: ClientContext, view: Goal.GoalView?): WorldLayout.Point?
	return if view and view.goal.Lay and not view.isMet then Way.placeOf(ctx, "goalBeast") else nil
end

-- Which beasts, or which giant, will do for `view`, for a player who did `done` goals.
function Sends.wanted(ctx: ClientContext, view: Goal.GoalView, done: number?): Tutorial.Wanted
	local goal = view.goal
	local lay = goal.Lay
	if lay and goal.Kind == "errand" and goal.Rarity == nil then
		return {
			spot = Sends.beastAt(ctx, view),
			biome = WorldLayout.biomes()[1],
			species = lay.Species,
			size = lay.Size,
			isMutant = if lay.Mutation then true else nil,
		}
	end
	local species = if goal.Kind == "legendary" then Homeward.legendary(ctx, done) else nil
	local waiting = ctx.BiomeControls.legendary()
	return {
		spot = Sends.beastAt(ctx, view),
		biome = goal.Biome,
		isEpic = goal.Kind == "epic",
		rarity = goal.Rarity,
		isMutant = if goal.Kind == "mutant" then true else nil,
		species = species,
		at = if species and waiting then waiting.at else nil,
		giant = view.giant,
	}
end

-- Whether the player has the coins for any upgrade.
local function canUpgrade(ctx: ClientContext): boolean
	local economy = ctx.EconomyControls
	-- Reason: UpgradeLevels has a field per upgrade name; read here by them.
	local levels = (economy.upgrades() :: any) :: { [string]: number }
	for _, name in Economy.UpgradeNames do
		local input = {
			name = name,
			level = levels[name],
			coins = economy.coins(),
			hasCart = ctx.CartControls.view() ~= nil,
		}
		if UpgradeRules.canBuy(input) then
			return true
		end
	end
	return false
end

local function canDo(ctx: ClientContext, view: Goal.GoalView): boolean
	local goal = view.goal
	if goal.Kind == "rebirths" then
		return false
	elseif goal.Kind == "upgrades" or goal.Task == "upgrade" then
		return canUpgrade(ctx)
	end
	return not PAID[goal.Kind] or view.have >= view.need
end

local function to(place: Goal.Place, view: Goal.GoalView?): Sending
	return { place = place, wanted = {}, isGuided = true, goal = if view then view.goal.Id else nil }
end

-- Where the player who did `done` goals is sent now, in the order of the line (Hud/GoalFace); nil while there is
-- nothing to go for, or coins to collect.
function Sends.now(ctx: ClientContext, done: number?): Sending?
	local goals = ctx.GoalControls
	local view = goals.view()
	if goals.prize() or (view and view.isMet) then
		return nil
	elseif goals.rebirthProgress() == 1 then
		local biome = goals.biomeFirst()
		if biome and biome.have < biome.need then
			return nil
		end
		return to(if biome then "Biomes" else "Rebirth", view)
	elseif goals.wantsAnother() and ctx.ProgressControls.training() == nil then
		return to("Beast", view)
	elseif view == nil or not canDo(ctx, view) then
		return nil
	end
	return {
		place = view.goal.Place,
		wanted = Sends.wanted(ctx, view, done),
		-- The window of the pen opens anywhere, and Help! is over the player who needs it.
		isGuided = view.goal.Place ~= "Pen" and view.goal.Kind ~= "help",
		goal = view.goal.Id,
	}
end

return Sends
