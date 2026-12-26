--!strict
-- GoalFace: what the player should do next, in words, and what a press on it does: what Hud/GoalLine says whole
-- and Hud/GoalTile in a tile.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Goal = require(ReplicatedStorage.Shared.Types.Goal)
local Toast = require(script.Parent.Parent.Primitives.Toast)
local OffTreadmill = require(script.Parent.OffTreadmill)

type ClientContext = ClientContext.ClientContext

local TEXTS = Copy.Goals
-- The icon of each kind of goal; one of a biome has that of the biome.
local ICONS: { [Goal.Kind]: string } = {
	beasts = "Paw",
	speed = "Speed",
	upgrades = "Upgrades",
	cart = "Cart",
	epic = "Paw",
	biome = "Meadow",
	beastOf = "Paw",
	rebirths = "Rebirth",
	mutant = "Sparkles",
	legendary = "Legendary",
	species = "Index",
	fullPen = "Paw",
	giant = "Calm",
	drink = "EnergyDrink",
	help = "Calm",
	nap = "Sleep",
	errand = "Paw",
}
table.freeze(ICONS)
-- The kinds with nothing to count: the bar would only say none or all, or what Hud/RebirthMeter says.
local AT_ONCE: { [Goal.Kind]: boolean } = { rebirths = true }
table.freeze(AT_ONCE)
-- The kinds that wear the icon of their biome, when they have one.
local IS_PLACE: { [Goal.Kind]: boolean } = { biome = true, errand = true }
table.freeze(IS_PLACE)
-- The errands that wear another icon than the paw.
local TASK_ICONS: { [string]: string } = { train = "Speed", visit = "Sleep", upgrade = "Upgrades" }
table.freeze(TASK_ICONS)

-- What the button says and what a press does. Two with the same `key` are the same thing to the player.
export type Face = {
	read key: string,
	read text: string,
	read theme: string,
	read icon: string,
	read calls: boolean,
	-- Whether it pulses for a press though it gives nothing yet.
	read beckons: boolean,
	read isWaiting: boolean,
	-- Whether a press claims coins; and what the bar says then: how many, or that it waits.
	read pays: boolean,
	read gives: string?,
	-- What a tile says when there is nothing to count.
	read short: string,
	read counts: Goal.GoalView?,
	read press: () -> (),
}

local GoalFace = {}

-- Runs `lead`, off the treadmill unless what it leads to is there.
local function guide(ctx: ClientContext, place: Goal.Place, lead: () -> ())
	if ctx.ProgressControls.training() == nil then
		lead()
	elseif place ~= "Treadmill" then
		OffTreadmill.leave(ctx, lead)
	end
end

-- What the line says of the goal of `view`, and its icon.
local function wordsOf(view: Goal.GoalView): (string, string)
	local goal, giant = view.goal, view.giant
	local text = if giant then TEXTS.Visit[giant] else TEXTS.List[goal.Id]
	local own = if IS_PLACE[goal.Kind] then goal.Biome else nil
	return text, own or TASK_ICONS[goal.Task or ""] or ICONS[goal.Kind]
end

-- The face of a goal that is not met yet.
local function goalFace(ctx: ClientContext, view: Goal.GoalView): Face
	local goal = view.goal
	local text, icon = wordsOf(view)
	return {
		key = goal.Id,
		text = text,
		theme = "blue",
		icon = icon,
		calls = false,
		-- Nothing else tells of the bed.
		beckons = goal.Kind == "nap",
		isWaiting = false,
		pays = false,
		short = TEXTS.Tile,
		counts = if view.need > 1 and not AT_ONCE[goal.Kind] then view else nil,
		press = function()
			if goal.Kind == "help" then
				-- The mark over that player leads there: an arrow would be a second guide.
				Toast.show(TEXTS.HelpHow, "good")
				return
			elseif goal.Kind == "drink" and ctx.ProgressControls.training() == nil then
				-- On a phone its button comes only with the training.
				Toast.show(TEXTS.DrinkHow, "good")
			end
			guide(ctx, goal.Place, ctx.GoalControls.lead)
		end,
	}
end

-- The face of the `coins` that the pen made while the player was away: what they came back for.
local function prizeFace(ctx: ClientContext, coins: number): Face
	local amount = Format.short(coins)
	return {
		key = "prize",
		text = string.format(TEXTS.Collect, amount),
		theme = "yellow",
		icon = "Coin",
		calls = true,
		beckons = false,
		isWaiting = false,
		pays = false,
		short = amount,
		counts = nil,
		press = function()
			guide(ctx, "Plate", ctx.GoalControls.leadToPrize)
		end,
	}
end

-- The face of another beast to bring: what who tucked nobody in is sent for.
local function anotherFace(ctx: ClientContext): Face
	return {
		key = "another",
		text = TEXTS.Another,
		theme = "blue",
		icon = "Paw",
		calls = false,
		beckons = false,
		isWaiting = false,
		pays = false,
		short = TEXTS.Tile,
		counts = nil,
		press = function()
			guide(ctx, "Beast", ctx.GoalControls.leadToAnother)
		end,
	}
end

-- The face of a pen without room for the beast in the arms of who closed its window: with them the menu is not there.
local function fullFace(ctx: ClientContext): Face
	return {
		key = "full",
		text = Copy.Panels.FullPen.Title,
		theme = "yellow",
		icon = "Paw",
		calls = true,
		beckons = false,
		isWaiting = false,
		pays = false,
		short = TEXTS.Tile,
		counts = nil,
		press = function()
			ctx.PanelControls.open("Pen")
		end,
	}
end

-- The face of a rebirth that can be done.
local function rebirthFace(ctx: ClientContext): Face
	return {
		key = "rebirth",
		text = TEXTS.CanRebirth,
		theme = "orange",
		icon = "Rebirth",
		calls = true,
		beckons = false,
		isWaiting = false,
		pays = false,
		short = TEXTS.RebirthReady,
		counts = nil,
		press = function()
			guide(ctx, "Rebirth", ctx.GoalControls.leadToRebirth)
		end,
	}
end

-- The face of the biome of `view`, which goes before a rebirth that would take its coins.
local function biomeFace(ctx: ClientContext, view: Goal.GoalView): Face
	local face = table.clone(goalFace(ctx, view) :: any)
	face.key = `first{view.goal.Id}`
	face.counts = view
	face.calls = view.have >= view.need
	face.press = function()
		guide(ctx, "Biomes", ctx.GoalControls.leadToBiome)
	end
	return face
end

-- What the line says now, whatever covers it; nil when there is nothing to do next.
local function faceOf(ctx: ClientContext): Face?
	local goals = ctx.GoalControls
	local prize, view = goals.prize(), goals.view()
	if prize then
		return prizeFace(ctx, prize)
	elseif view and view.isMet then
		local isWaiting = goals.isClaiming()
		-- It still says what the goal was: three that pay the same read as three, and not as a button that is stuck.
		local text, icon = wordsOf(view)
		return {
			key = `claim{view.number}{isWaiting}`,
			text = text,
			theme = "green",
			icon = icon,
			calls = not isWaiting,
			beckons = false,
			isWaiting = isWaiting,
			pays = true,
			gives = if isWaiting
				then TEXTS.Waiting
				else string.format(TEXTS.Claim, Format.short(view.reward)),
			short = TEXTS.Tile,
			counts = nil,
			press = goals.claim,
		}
	elseif goals.rebirthProgress() == 1 then
		local biome = goals.biomeFirst()
		return if biome then biomeFace(ctx, biome) else rebirthFace(ctx)
	elseif goals.wantsAnother() and ctx.ProgressControls.training() == nil then
		return anotherFace(ctx)
	end
	return if view then goalFace(ctx, view) else nil
end

-- Whether `face` serves the player now: who trains is told what they got, what is done there and what is time to get
-- off for (OffTreadmill). For the rest Hud/TrainingGoal has the word.
local function serves(ctx: ClientContext, face: Face): boolean
	local view = ctx.GoalControls.view()
	return ctx.ProgressControls.training() == nil
		or face.calls
		or face.isWaiting
		or (view ~= nil and view.goal.Place == "Treadmill")
		or OffTreadmill.isDue(ctx)
end

-- What serves the player now, whoever else speaks; nil with a beast in the arms, unless the pen has no room for it, and
-- when there is nothing to do.
function GoalFace.now(ctx: ClientContext): Face?
	if ctx.EconomyControls.fullPen() then
		return fullFace(ctx)
	end
	local face = if #ctx.TripControls.cargo() == 0 then faceOf(ctx) else nil
	return if face and serves(ctx, face) then face else nil
end

return GoalFace
