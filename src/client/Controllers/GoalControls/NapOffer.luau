--!strict
-- NapOffer: for how long a first nap in the Dream Bed is asked for (spec 011, AJ): while a beast would grow and,
-- in each visit, for as long as it was there to be read. Who opened the pen while it was asked for, and so saw its
-- button, has less, by the clock: the window covers the line, and who opens and closes it is stuck (spec 012, BH).
-- After that it gives way: who tucks nobody in needs the line to say what comes next, and who tried is sent for
-- another beast (Another). A try ends once a beast sleeps or none is left that would grow: nobody is sent for it when
-- the bed is free again. Only this visit remembers it; the next one asks again.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local DreamRules = require(ReplicatedStorage.Shared.Rules.DreamRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Another = require(script.Parent.Another)

type ClientContext = ClientContext.ClientContext

-- How often it looks whether the goal is in sight.
local LOOK_SECONDS = 1
-- The Id of the goal.
local NAP = "nap"
-- The window with its button.
local PANEL: ClientContext.PanelName = "Pen"

local NapOffer = {}

-- How long it was in sight in this visit, when that was last looked at and when the player tried.
local seenSeconds, lookedAt = 0, 0
local triedAt: number? = nil
local isShown, isOver = false, false

-- Whether the player may be asked to put a beast in the bed now.
function NapOffer.isOpen(ctx: ClientContext): boolean
	local economy = ctx.EconomyControls
	return not isOver and economy.bedState() == "ready" and DreamRules.anyGrows(economy.pen())
end

-- Hears which goal the HUD says now, by its Id, whole or folded to a tile; nil for none: behind a window, or with
-- another thing to say in its place, nobody reads it.
function NapOffer.noteShown(goal: string?)
	isShown = goal == NAP
end

-- Notes when the player opens the window of the pen while the goal is asked for, and when that try is over, until
-- `trove` is cleaned.
function NapOffer.follow(ctx: ClientContext, clock: () -> number, trove: Packages.Trove)
	trove:Connect(ctx.PanelControls.Changed, function(panel: ClientContext.PanelName?)
		local view = ctx.GoalControls.view()
		if panel == PANEL and view and view.goal.Id == NAP and not view.isMet then
			triedAt = triedAt or clock()
		end
	end)
	-- It hears of the pen and of the bed: a look a second would miss who tucks one in and takes it out at once.
	trove:Connect(ctx.EconomyControls.PenChanged, function()
		if triedAt and not NapOffer.isOpen(ctx) then
			-- The next one they bring has the whole time, also of who read the line for long.
			triedAt, seenSeconds = nil, 0
		end
	end)
end

-- Whether who tried had their time: with the window open its button still calls.
local function isTired(ctx: ClientContext, now: number): boolean
	return triedAt ~= nil
		and now - triedAt >= Goals.NapTrySeconds
		and ctx.PanelControls.current() ~= PANEL
end

-- Counts the time up to `now`, once a second. Returns whether it, or what came in its place, is just over.
function NapOffer.look(ctx: ClientContext, now: number): boolean
	local passed = now - lookedAt
	if passed < LOOK_SECONDS then
		return false
	end
	lookedAt = now
	if isOver then
		return Another.look(ctx)
	elseif not NapOffer.isOpen(ctx) then
		return false
	elseif isShown then
		-- A game that froze, or that has just begun, does not take the turn of the goal.
		seenSeconds += math.min(passed, 2 * LOOK_SECONDS)
	end
	if triedAt then
		-- However long they read the line: they are sent for another beast.
		isOver = isTired(ctx, now)
		if isOver then
			Another.begin(ctx, now)
		end
	else
		isOver = seenSeconds >= Goals.NapSeconds
	end
	return isOver
end

return NapOffer
