--!strict
-- Extras: what a kid of tests/playtest does of the things nobody has to do (spec 009): the goals past the
-- list and the errands, the bubbles of the treadmill and helping others. A kid without them plays as if they
-- were not there.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local Help = require(ReplicatedStorage.Shared.Config.Help)
local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local GoalRules = require(ReplicatedStorage.Shared.Rules.GoalRules)
local HelpRules = require(ReplicatedStorage.Shared.Rules.HelpRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Goal = require(ReplicatedStorage.Shared.Types.Goal)
local Kid = require(script.Parent.Kid)

type Kid = Kid.Kid

-- How long after a bubble comes out a kid touches it.
local TOUCH_SECONDS = 0.6

local Extras = {}

-- What the goals look at of the player of `kid`; nil while its profile is not there.
local function factsOf(kid: Kid): Goal.Facts?
	local session, ctx = Kid.sessionOf(kid), kid.h.ctx
	local profile = if session then session.profile else nil
	if session == nil or profile == nil then
		return nil
	end
	return {
		beasts = ctx.Pen.countOf(session),
		speed = profile.speed,
		rebirths = profile.rebirths,
		upgrades = profile.upgrades,
		biomes = ctx.Biomes.ownedOf(session),
		collection = profile.collection,
		coins = profile.coins,
		penSpace = ctx.Pen.capacityOf(session),
		giant = profile.goalTally.giant,
	}
end

-- Collects every goal that is met, big ones and errands too.
function Extras.claim(kid: Kid)
	while true do
		local session, facts = Kid.sessionOf(kid), factsOf(kid)
		local profile = if session then session.profile else nil
		if profile == nil or facts == nil then
			return
		end
		local step = GoalRules.next(profile.goalsDone, profile.goalTally, facts)
		if not step.isMet or not Kid.ask(kid, "ClaimGoal", { goal = step.number }) then
			return
		end
		Kid.wait(kid, 1)
	end
end

-- Those of `beasts` that count for the errand of `kid`; all of them without one, or when none does.
function Extras.wanted(kid: Kid, beasts: { Beast.Record }): { Beast.Record }
	local session = Kid.sessionOf(kid)
	local profile = if session then session.profile else nil
	if not kid.extras.goals or profile == nil or profile.goalsDone < Goals.ErrandsFrom then
		return beasts
	end
	local errand = GoalRules.errand(profile.goalTally.errands)
	local found: { Beast.Record } = {}
	for _, beast in beasts do
		local entry = { species = beast.species, mutation = beast.mutation, size = beast.size }
		if GoalRules.counts(errand, entry) then
			table.insert(found, beast)
		end
	end
	return if #found > 0 then found else beasts
end

-- Trains `seconds` on the treadmill it is on, touching every bubble that comes out.
function Extras.pop(kid: Kid, seconds: number)
	local from = kid.h.clock:now()
	local count = math.floor((seconds - TOUCH_SECONDS) / Treadmill.Bubbles.Every)
	for number = 1, count do
		local at = from + number * Treadmill.Bubbles.Every + TOUCH_SECONDS
		Kid.wait(kid, at - kid.h.clock:now())
		Kid.ask(kid, "PopBubble", { bubble = number })
	end
	Kid.wait(kid, from + seconds - kid.h.clock:now())
end

-- Pays `kid` the most that helping can go on giving: MostInWindow times in each window, and without the time it
-- takes, as if there always were somebody to help on its way. What it is late for, all at once.
function Extras.help(kid: Kid)
	local session, now = Kid.sessionOf(kid), kid.h.clock:now()
	if session == nil then
		return
	end
	local from = kid.helpsAt or now
	while from <= now do
		from += Help.WindowSeconds / Help.MostInWindow
		kid.h.ctx.Wallet.change(session, HelpRules.coins(kid.h.ctx.Pen.rateOf(session)), "help")
	end
	kid.helpsAt = from
end

return Extras
