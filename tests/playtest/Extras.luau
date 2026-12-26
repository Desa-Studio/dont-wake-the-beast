--!strict
-- Extras: what a kid of tests/playtest does of the things nobody has to do (spec 009): the goals past the
-- list and the errands, the bubbles of the treadmill and helping others. A kid without them plays as if they
-- were not there.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local Help = require(ReplicatedStorage.Shared.Config.Help)
local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local ErrandRules = require(ReplicatedStorage.Shared.Rules.ErrandRules)
local GiantRules = require(ReplicatedStorage.Shared.Rules.GiantRules)
local GoalRules = require(ReplicatedStorage.Shared.Rules.GoalRules)
local HelpRules = require(ReplicatedStorage.Shared.Rules.HelpRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Goal = require(ReplicatedStorage.Shared.Types.Goal)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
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
		drank = GoalRules.drinkPaid(profile.goalTally),
		helped = profile.goalTally.big[Goals.Deeds.Helped] == true,
		tucked = profile.goalTally.big[Goals.Deeds.Tucked] == true,
		early = GoalRules.earlyOf(profile.goalTally),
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

-- The profile of `kid`, if it does errands and has one in course.
local function errandProfile(kid: Kid): Profile.Profile?
	local session = Kid.sessionOf(kid)
	local profile = if session then session.profile else nil
	local isIt = kid.extras.goals and profile ~= nil and profile.goalsDone >= Goals.ErrandsFrom
	return if isIt then profile else nil
end

-- Those of `beasts` that count for the errand of `kid`; all of them without one, or when none does.
function Extras.wanted(kid: Kid, beasts: { Beast.Record }): { Beast.Record }
	local profile = errandProfile(kid)
	if profile == nil then
		return beasts
	end
	local errand = ErrandRules.at(profile.goalTally.errands)
	local found: { Beast.Record } = {}
	for _, beast in beasts do
		if ErrandRules.counts(errand, { species = beast.species, mutation = beast.mutation }) then
			table.insert(found, beast)
		end
	end
	return if #found > 0 then found else beasts
end

-- Goes to see the giant that the errand of `kid` asks for, if it asks for one. What the other errands ask for
-- it does anyway: it trains, brings beasts and buys.
function Extras.visit(kid: Kid)
	local session, at, profile = Kid.sessionOf(kid), Kid.positionOf(kid), errandProfile(kid)
	if session == nil or at == nil or profile == nil then
		return
	end
	local owned = kid.h.ctx.Biomes.ownedOf(session)
	local name = ErrandRules.giantOf(profile.goalTally.errands, owned)
	if name == nil or profile.goalTally.count > 0 then
		return
	end
	local spot = GiantRules.nearestSpot(name, at)
	if Kid.walkTo(kid, { x = spot.X, z = spot.Y }, Goals.VisitStuds - 5) then
		-- The server looks once a second.
		Kid.wait(kid, 2)
		Extras.claim(kid)
	end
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
