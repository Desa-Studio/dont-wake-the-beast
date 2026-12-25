--!strict
-- Kids: the five ways of playing of tests/playtest. Each plays without end; Day says for how long.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local EscapeRules = require(ReplicatedStorage.Shared.Rules.EscapeRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local ShopTypes = require(ReplicatedStorage.Shared.Types.Shop)
local AnyRequest = require(ReplicatedStorage.Tests.security.AnyRequest)
local Extras = require(script.Parent.Extras)
local Kid = require(script.Parent.Kid)
local Play = require(script.Parent.Play)

type Kid = Kid.Kid

-- The training of an active player in each round, as in tests/balance.
local TRAIN_SECONDS = 30
-- How many beasts in a row an active player goes for before it does something else.
local HUNTS = 5
-- The most seconds a prompt of Roblox stays open.
local PROMPT_SECONDS = 8
-- How long the one who gets bored stays away or still, at most.
local BORED_SECONDS = 90
-- How many times the one who wakes them up jumps before it lets a beast go.
local JUMPS = 40

-- How many ticks a capture is held.
local HOLD_TICKS = math.ceil(TripConfig.CaptureHoldSeconds / Kid.TICK) + 1

local ANSWERS: { Play.Answer } = { "pays", "closes", "closes", "forgets" }
-- What the kid of the shop does, one after the other, at random.
local ERRANDS = {
	"BuyUpgrade",
	"BuyEnergyDrink",
	"BuyBiome",
	"SetCompanion",
	"SetSettings",
	"SellBeast",
	"DreamBed",
	"ClaimSpeciesReward",
	"ClaimCollectionReward",
	"ClaimGoal",
	"RedeemCode",
	"CartTakeOut",
	"CartPark",
	"CartRepair",
	"Rebirth",
}

local Kids = {}

-- One of `list` by the luck of `kid`; nil for an empty one.
local function any(kid: Kid, list: { Beast.Record }): Beast.Record?
	return if #list > 0 then AnyRequest.pick(kid.rng, list) else nil
end

-- What everybody does between two trips: collects, spends and trains.
local function round(kid: Kid, trainSeconds: number)
	Play.collect(kid)
	Play.spend(kid)
	if kid.isCareful then
		Play.trainFor(kid, trainSeconds)
	else
		Play.train(kid, trainSeconds)
	end
end

-- Goes for one of the beasts it can bring. Returns whether it got it: somebody else may be faster.
local function hunt(kid: Kid): boolean
	local beasts = Extras.wanted(kid, Play.beasts(kid))
	local beast = if Kid.flips(kid, 0.5) then Play.best(beasts) else any(kid, beasts)
	if beast and Kid.flips(kid, 0.2) then
		Kid.ask(kid, "CaptureStart", { beastId = beast.id })
		beast = any(kid, beasts)
	end
	return beast ~= nil and Play.capture(kid, beast)
end

-- Goes for another beast and another biome all the time, and often changes its mind on the way. When
-- somebody else takes the beast it goes for, it turns to another one there and then. With a cart, it fills it.
function Kids.runner(kid: Kid)
	while true do
		Extras.visit(kid)
		Play.hitch(kid)
		for _ = 1, HUNTS do
			if hunt(kid) and Play.roomOf(kid) == 0 then
				break
			end
		end
		if Kid.cargoOf(kid) > 0 then
			Play.home(kid)
		end
		round(kid, TRAIN_SECONDS)
		Kid.wait(kid, 0)
	end
end

-- Buys, tries on and cancels everything it can, and brings a beast now and then to pay for it.
function Kids.shopper(kid: Kid)
	while true do
		for _ = 1, kid.rng:NextInteger(3, 10) do
			local session = Kid.sessionOf(kid)
			local dice = kid.rng:NextNumber()
			if dice < 0.25 then
				local key = AnyRequest.pick(kid.rng, ShopTypes.ProductKeys)
				local answer = AnyRequest.pick(kid.rng, ANSWERS)
				Play.buy(kid, key, answer, kid.rng:NextInteger(0, PROMPT_SECONDS))
			elseif dice < 0.32 then
				local key = AnyRequest.pick(kid.rng, ShopTypes.PassKeys)
				if kid.player and Kid.ask(kid, "BuyPass", { key = key }) then
					local isBought = Kid.flips(kid, 0.3)
					Kid.wait(kid, 2)
					kid.h.marketplace:own(kid.id, key, isBought)
					kid.h.marketplace:closePrompt(kid.player, key, isBought)
				end
			elseif session then
				local name = AnyRequest.pick(kid.rng, ERRANDS)
				Kid.ask(kid, name, AnyRequest.argsOf(kid, session, name))
			end
			Kid.wait(kid, 1)
		end
		local beast = Play.best(Play.beasts(kid))
		if beast and Play.capture(kid, beast) then
			Play.home(kid)
		end
		round(kid, TRAIN_SECONDS)
	end
end

-- Somewhere a kid who does not look runs to: a place of its plot, one of the plaza or a beast.
local function somewhere(kid: Kid): WorldLayout.Point
	local plot, dice = Kid.plotOf(kid), kid.rng:NextNumber()
	local beast = any(kid, Play.beasts(kid, true))
	if beast and dice < 0.5 then
		return { x = beast.position.X, z = beast.position.Z }
	elseif dice < 0.9 then
		return AnyRequest.pick(
			kid.rng,
			{ plot.delivery.center, plot.plate.center, plot.treadmill, plot.cart }
		)
	end
	return { x = kid.rng:NextNumber(-90, 90), z = -30 }
end

-- Presses everything, at any time and several times a tick, and runs about meanwhile.
function Kids.masher(kid: Kid)
	while true do
		local to = somewhere(kid)
		-- While it holds the button of a capture it presses all the others.
		local isHolding = false
		local function press(): boolean
			local session = Kid.sessionOf(kid)
			if session and Kid.flips(kid, 0.6) then
				for _ = 1, kid.rng:NextInteger(1, 4) do
					local name = AnyRequest.pick(kid.rng, AnyRequest.NAMES)
					if not (isHolding and string.find(name, "Capture", 1, true)) then
						Kid.ask(kid, name, AnyRequest.argsOf(kid, session, name))
					end
				end
			end
			if Kid.flips(kid, 0.1) then
				Kid.jump(kid)
			end
			return Kid.flips(kid, 0.01)
		end
		Kid.walkTo(kid, to, 3, press)
		isHolding = true
		local beast = AnyRequest.beastId(kid, assert(Kid.sessionOf(kid)))
		Kid.ask(kid, "CaptureStart", { beastId = beast })
		for _ = 1, HOLD_TICKS do
			press()
			Kid.wait(kid, 0)
		end
		Kid.ask(kid, "CaptureFinish", { beastId = beast })
		isHolding = false
		if Kid.cargoOf(kid) > 0 and Kid.flips(kid, 0.7) then
			Play.home(kid)
		end
	end
end

-- Goes away and comes back some time later, soon most of the times.
local function goOut(kid: Kid)
	Kid.leave(kid)
	Kid.wait(kid, if Kid.flips(kid, 0.6) then 2 else kid.rng:NextInteger(5, BORED_SECONDS))
	Kid.enter(kid)
	Kid.wait(kid, 1)
end

-- Does things by halves: leaves, dies or stands still in the middle of any of them.
function Kids.idler(kid: Kid)
	local function isBored(): boolean
		return Kid.flips(kid, 0.01)
	end
	while true do
		local beast = Play.best(Play.beasts(kid))
		local dice = kid.rng:NextNumber()
		if beast and dice < 0.3 then
			-- In the middle of a capture.
			Kid.walkTo(kid, { x = beast.position.X, z = beast.position.Z }, 2, isBored)
			Kid.ask(kid, "CaptureStart", { beastId = beast.id })
			Kid.wait(kid, 0.6)
		elseif beast and dice < 0.7 then
			-- In the middle of the way home, of a Calm or of the escape window.
			if Play.capture(kid, beast) then
				Kid.walkTo(kid, Kid.plotOf(kid).delivery.center, 3, isBored)
				Kid.ask(kid, "CalmStart")
				Kid.wait(kid, kid.rng:NextInteger(0, 60))
				Kid.ask(kid, "SecondChanceRequest")
			end
		elseif dice < 0.85 and Kid.walkTo(kid, Kid.plotOf(kid).treadmill, 1, isBored) then
			-- In the middle of its training.
			Kid.ask(kid, "TreadmillMount")
			Kid.wait(kid, kid.rng:NextInteger(5, 40))
		else
			Play.home(kid)
			round(kid, 5)
		end
		dice = kid.rng:NextNumber()
		if dice < 0.4 then
			goOut(kid)
		elseif dice < 0.55 then
			Kid.die(kid)
			Kid.wait(kid, 5)
			Kid.respawn(kid)
		elseif dice < 0.7 then
			Kid.wait(kid, kid.rng:NextInteger(5, BORED_SECONDS))
		end
		Kid.wait(kid, 0)
	end
end

-- Jumps until what it carries is awake and gone, or until it has jumped enough.
local function wakeUp(kid: Kid)
	for _ = 1, JUMPS do
		if Kid.cargoOf(kid) == 0 then
			return
		end
		Kid.jump(kid)
		Kid.wait(kid, 0.6)
		if kid.taken.SecondChanceRequest and Kid.flips(kid, 0.05) then
			Kid.ask(kid, "CalmStart")
		end
		-- In turns: few of its beasts get to be offered one.
		local answer = ANSWERS[(kid.taken.SecondChanceRequest or 0) % #ANSWERS + 1]
		if Play.buy(kid, "SecondChance", answer, kid.rng:NextInteger(0, PROMPT_SECONDS)) then
			Kid.wait(kid, 1)
		end
	end
end

-- Those of `beasts` that a Second Chance is offered for; when there is none, those that are not Common.
local function valuable(beasts: { Beast.Record }): { Beast.Record }
	local worthy: { Beast.Record }, rares: { Beast.Record } = {}, {}
	for _, beast in beasts do
		if
			EscapeRules.opensWindow(
				{ { species = beast.species, mutation = beast.mutation } },
				false
			)
		then
			table.insert(worthy, beast)
		elseif BeastRegistry.get(beast.species).rarity ~= "Common" then
			table.insert(rares, beast)
		end
	end
	return if #worthy > 0 then worthy else rares
end

-- Takes the best beasts there are, one it can hardly carry most of the times, and wakes them up; with a
-- cart, all of those it holds. It brings one home now and then.
function Kids.waker(kid: Kid)
	while true do
		Kid.walkTo(kid, Kid.plotOf(kid).cart, 1)
		Kid.ask(kid, "CartTakeOut")
		for _ = 1, 3 do
			local beast = any(kid, valuable(Play.beasts(kid, true)))
			if beast then
				Play.capture(kid, beast)
			end
		end
		Kid.ask(kid, "SprintSet", { on = Kid.flips(kid, 0.5) })
		if Kid.flips(kid, 0.75) then
			wakeUp(kid)
		end
		Kid.ask(kid, "SprintSet", { on = false })
		Play.home(kid)
		round(kid, TRAIN_SECONDS)
	end
end

return Kids
