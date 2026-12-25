--!strict
-- NapOffer: for how long a first nap in the Dream Bed is asked for (spec 011, AJ): while a beast would grow and,
-- in each visit, for as long as it was in sight. After that it gives way: who tucks nobody in needs the line to
-- say what comes next. Only this visit remembers it; the next one asks again.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local DreamRules = require(ReplicatedStorage.Shared.Rules.DreamRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

type ClientContext = ClientContext.ClientContext

-- How often it looks whether the goal is in sight.
local LOOK_SECONDS = 1

local NapOffer = {}

-- How long it was in sight in this visit, and when that was last looked at.
local seenSeconds, lookedAt = 0, 0

-- Whether the player may be asked to put a beast in the bed now.
function NapOffer.isOpen(ctx: ClientContext): boolean
	local economy = ctx.EconomyControls
	return seenSeconds < Goals.NapSeconds
		and economy.bedState() == "ready"
		and DreamRules.anyGrows(economy.pen())
end

-- Whether the line of goals says it: it goes away with a beast in the arms and under a window.
local function isInSight(ctx: ClientContext): boolean
	if #ctx.TripControls.cargo() > 0 or ctx.PanelControls.current() ~= nil then
		return false
	end
	local view = ctx.GoalControls.view()
	return view ~= nil and view.goal.Kind == "nap" and not view.isMet
end

-- Counts the time in sight up to `now`, once a second. Returns whether it has just given way.
function NapOffer.look(ctx: ClientContext, now: number): boolean
	local passed = now - lookedAt
	if passed < LOOK_SECONDS then
		return false
	end
	lookedAt = now
	if not NapOffer.isOpen(ctx) or not isInSight(ctx) then
		return false
	end
	-- A game that froze, or that has just begun, does not take the turn of the goal.
	seenSeconds += math.min(passed, 2 * LOOK_SECONDS)
	return seenSeconds >= Goals.NapSeconds
end

return NapOffer
