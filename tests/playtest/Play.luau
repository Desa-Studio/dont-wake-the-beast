--!strict
-- Play: what the kids of tests/playtest know how to do: choose a beast as the mark over it says, go for
-- it, bring it home, collect, buy, train and pay in the shop, each through the actions of a client.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local BiomeRules = require(ReplicatedStorage.Shared.Rules.BiomeRules)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local MovementRules = require(ReplicatedStorage.Shared.Rules.MovementRules)
local RebirthRules = require(ReplicatedStorage.Shared.Rules.RebirthRules)
local SizeRules = require(ReplicatedStorage.Shared.Rules.SizeRules)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local CartRules = require(ReplicatedStorage.Shared.Rules.CartRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local ShopTypes = require(ReplicatedStorage.Shared.Types.Shop)
local Extras = require(script.Parent.Extras)
local Kid = require(script.Parent.Kid)

type Kid = Kid.Kid

-- How far from a beast a kid stops to capture it, in studs.
local BESIDE = 2
-- How long a kid waits at home for the server to take in what it brings.
local HOME_SECONDS = 1
-- How low the bar of a beast is when a careful kid stops to calm it.
local CALM_AT = 30
-- How long it goes on trying to leave a beast at home: one that is awake in the cart does not go in.
local HOME_TRIES = 20

local Play = {}

-- What the server keeps of `kid`; nil while it is out of the game or its profile is not loaded.
function Play.profileOf(kid: Kid): Profile.Profile?
	local session = Kid.sessionOf(kid)
	return if session and session.state == "ready" then session.profile else nil
end

-- What the mark over `beast` tells the player of `profile`: reach, tight or too heavy.
local function markOf(kid: Kid, profile: Profile.Profile, beast: Beast.Record): string
	local home = Kid.plotOf(kid).delivery.center
	local x, z = beast.position.X - home.x, beast.position.Z - home.z
	local session = assert(Kid.sessionOf(kid), "expected a kid in the game")
	local ctx = kid.h.ctx
	local weight = SizeRules.weight(beast.species, beast.size)
	if ctx.Carts.isOut(session) then
		weight = CartRules.loadWeight(weight)
	end
	return MovementRules.indicator(
		profile.speed,
		weight + ctx.Trip.loadOf(session).weight,
		BeastRegistry.get(beast.species).sleepDrain,
		math.sqrt(x * x + z * z)
	)
end

-- The beasts that sleep in a biome `kid` has open and that their screen shows, those marked reach alone unless `isBold`.
function Play.beasts(kid: Kid, isBold: boolean?): { Beast.Record }
	local session, profile = Kid.sessionOf(kid), Play.profileOf(kid)
	local found: { Beast.Record } = {}
	if session == nil or profile == nil then
		return found
	end
	local me = session.userId
	local biomes = WorldLayout.biomes()
	for _, beast in kid.h.ctx.Beasts.all() do
		local biome = beast.stray or BeastRegistry.get(beast.species).biome
		if
			beast.state == "Sleeping"
			and (beast.laidFor == nil or beast.laidFor == me)
			and BiomeRules.isOpen(profile.biomes, biome, biomes)
			and (isBold or markOf(kid, profile, beast) == "reach")
		then
			table.insert(found, beast)
		end
	end
	return found
end

-- The beast of `list` that makes the most coins; nil for an empty one.
function Play.best(list: { Beast.Record }): Beast.Record?
	local best: Beast.Record?, most = nil, -math.huge
	for _, beast in list do
		local worth = EconomyRules.sellValue({
			species = beast.species,
			mutation = beast.mutation,
			size = beast.size,
		})
		if worth > most then
			best, most = beast, worth
		end
	end
	return best
end

-- The beast of `list` nearest to the plot of `kid`; nil for an empty one.
function Play.nearest(kid: Kid, list: { Beast.Record }): Beast.Record?
	local nearest: Beast.Record?, least = nil, math.huge
	local home = Kid.plotOf(kid).delivery.center
	for _, beast in list do
		local distance = (beast.position - Vector3.new(home.x, beast.position.Y, home.z)).Magnitude
		if distance < least then
			nearest, least = beast, distance
		end
	end
	return nearest
end

-- Walks to `beast` and captures it. False when somebody else got it first, or something else failed.
function Play.capture(kid: Kid, beast: Beast.Record): boolean
	local function isGone(): boolean
		local now = kid.h.ctx.Beasts.get(beast.id)
		return now == nil or now.state ~= "Sleeping"
	end
	local at: WorldLayout.Point = { x = beast.position.X, z = beast.position.Z }
	if not Kid.walkTo(kid, at, BESIDE, isGone) then
		return false
	end
	if not Kid.ask(kid, "CaptureStart", { beastId = beast.id }) then
		return false
	end
	Kid.wait(kid, TripConfig.CaptureHoldSeconds + Kid.TICK)
	return (Kid.ask(kid, "CaptureFinish", { beastId = beast.id }))
end

-- Takes the cart out, if there is one that is parked. With it out, it holds more than the arms.
function Play.hitch(kid: Kid)
	local session = Kid.sessionOf(kid)
	local view = if session then kid.h.ctx.Carts.viewOf(session) else nil
	if view and view.mode == "parked" and Kid.walkTo(kid, Kid.plotOf(kid).cart, 1) then
		Kid.ask(kid, "CartTakeOut")
	end
end

-- How many beasts `kid` can carry now.
function Play.roomOf(kid: Kid): number
	local session = Kid.sessionOf(kid)
	local slots = if session then kid.h.ctx.Carts.slotsOf(session) else 0
	return math.max(slots, 1) - Kid.cargoOf(kid)
end

-- With the pen full, sells what gives the least: the beast that arrives or one of the pen.
local function makeRoom(kid: Kid)
	local session = Kid.sessionOf(kid)
	local cargo = if session then kid.h.ctx.Trip.cargoOf(session) else {}
	local beast = if cargo[1] then kid.h.ctx.Beasts.get(cargo[1]) else nil
	if session == nil or beast == nil then
		return
	end
	local worst: Economy.PenEntry =
		{ species = beast.species, mutation = beast.mutation, size = beast.size }
	local index = 0
	for place, entry in kid.h.ctx.Pen.entriesOf(session) do
		if EconomyRules.sellValue(entry) < EconomyRules.sellValue(worst) then
			worst, index = entry, place
		end
	end
	Kid.ask(kid, "ResolveFullPen", {
		index = index,
		species = worst.species,
		mutation = worst.mutation,
		size = worst.size,
	})
end

-- Whether a beast `kid` carries is about to wake up, or awake in the cart, and a Calm is left for it.
local function needsCalm(kid: Kid): boolean
	local session = Kid.sessionOf(kid)
	if session == nil or kid.h.ctx.Trip.calmChargesOf(session) == 0 then
		return false
	end
	for _, meter in kid.h.ctx.Trip.metersOf(session) do
		if SleepRules.meterAt(meter, kid.h.clock:now()) < CALM_AT then
			return true
		end
	end
	return false
end

-- Stands still for a Calm.
local function calm(kid: Kid)
	Kid.wait(kid, 2 * Kid.TICK)
	Kid.ask(kid, "CalmStart")
	Kid.wait(kid, TripConfig.CalmSeconds + 2 * Kid.TICK)
end

-- Takes what `kid` carries home, making room for it. Returns whether its arms are empty because it all
-- went in.
function Play.home(kid: Kid): boolean
	local delivered = kid.delivered
	local function isEmpty(): boolean
		return Kid.cargoOf(kid) == 0
	end
	local function stops(): boolean
		return isEmpty() or (kid.isCareful and needsCalm(kid))
	end
	while
		Kid.positionOf(kid) and not Kid.walkTo(kid, Kid.plotOf(kid).delivery.center, 0.5, stops)
	do
		if isEmpty() or #kid.stuck > 0 then
			break
		end
		calm(kid)
	end
	for _ = 1, HOME_TRIES do
		if isEmpty() or Kid.positionOf(kid) == nil then
			break
		end
		Kid.wait(kid, HOME_SECONDS)
		if needsCalm(kid) then
			calm(kid)
		elseif not isEmpty() then
			makeRoom(kid)
		end
	end
	return kid.delivered > delivered
end

-- Collects the coins of the pen.
function Play.collect(kid: Kid): boolean
	if Kid.positionOf(kid) == nil then
		return false
	end
	local isThere = Kid.walkTo(kid, Kid.plotOf(kid).plate.center)
	Kid.wait(kid, 2 * Kid.TICK)
	return isThere
end

-- Trains `seconds` on the own treadmill.
function Play.train(kid: Kid, seconds: number): boolean
	if Kid.positionOf(kid) == nil or not Kid.walkTo(kid, Kid.plotOf(kid).treadmill, 1) then
		return false
	end
	if not Kid.ask(kid, "TreadmillMount") then
		return false
	end
	if kid.extras.bubbles then
		Extras.pop(kid, seconds)
	else
		Kid.wait(kid, seconds)
	end
	return (Kid.ask(kid, "TreadmillDismount"))
end

-- The cheapest upgrade the coins of `profile` pay for; nil when there is none.
local function cheapest(profile: Profile.Profile, hasCart: boolean): string?
	local best: string?, least = nil, math.huge
	for _, name in Economy.UpgradeNames do
		-- Reason: the levels are read by the name of the upgrade.
		local level = (profile.upgrades :: any)[name] :: number
		local input = { name = name, level = level, coins = profile.coins, hasCart = hasCart }
		local price = UpgradeRules.price(name, level)
		if price and price < least and UpgradeRules.canBuy(input) then
			best, least = name, price
		end
	end
	return best
end

-- Spends the coins as an active player: the goal, a rebirth, the next biome and every upgrade.
function Play.spend(kid: Kid)
	local profile = Play.profileOf(kid)
	if profile == nil then
		return
	end
	if kid.extras.helps then
		Extras.help(kid)
	end
	if kid.extras.goals then
		Extras.claim(kid)
	end
	-- The list alone, for who does nothing else.
	while
		profile.goalsDone < #Goals.List
		and Kid.ask(kid, "ClaimGoal", { goal = profile.goalsDone + 1 })
	do
		Kid.wait(kid, 1)
	end
	if Kid.ask(kid, "Rebirth") or (kid.isCareful and Play.isSaving(kid)) then
		return
	end
	for _, name in WorldLayout.biomes() do
		local canBuy = BiomeRules.canBuy(profile.biomes, name, profile.coins, WorldLayout.biomes())
		if canBuy then
			Kid.ask(kid, "BuyBiome", { name = name })
		end
	end
	while true do
		local name = cheapest(profile, profile.rebirths >= 2)
		if name == nil then
			return
		end
		Kid.ask(kid, "BuyUpgrade", { name = name })
		Kid.wait(kid, 1)
	end
end

-- Trains `seconds`; or, with the coins of the next rebirth already there, until it can be done.
function Play.trainFor(kid: Kid, seconds: number)
	while Play.train(kid, seconds) do
		local profile = Play.profileOf(kid)
		local step = if profile then RebirthRules.next(profile.rebirths) else nil
		if profile == nil or step == nil or profile.coins < step.Coins then
			return
		elseif Kid.ask(kid, "Rebirth") then
			return
		end
	end
end

-- Whether `kid` only lacks the Speed of the next rebirth: nothing it buys now is worth it.
function Play.isSaving(kid: Kid): boolean
	local profile = Play.profileOf(kid)
	local step = if profile then RebirthRules.next(profile.rebirths) else nil
	return profile ~= nil
		and step ~= nil
		and profile.coins >= step.Coins
		and profile.speed < step.Speed
end

-- What a player can answer to a prompt of Roblox.
export type Answer = "pays" | "closes" | "forgets"

-- Asks for the prompt of the product `key` and answers it after `seconds`. The receipt of what is paid may
-- come before the client says that the prompt closed, or after. Returns whether it opened.
function Play.buy(kid: Kid, key: ShopTypes.ProductKey, answer: Answer, seconds: number): boolean
	local isAsked = if key == "SecondChance"
		then Kid.ask(kid, "SecondChanceRequest")
		else Kid.ask(kid, "BuyProduct", { key = key })
	if not isAsked then
		return false
	end
	Kid.wait(kid, seconds)
	local isLate = Kid.flips(kid, 0.5)
	if answer == "pays" and not isLate then
		Play.receipt(kid, key)
	end
	if answer ~= "forgets" then
		Kid.ask(kid, "PromptClosed", { key = key, isPurchased = answer == "pays" })
	end
	if answer == "pays" and isLate then
		Kid.wait(kid, 1)
		Play.receipt(kid, key)
	end
	return true
end

-- The receipt of a purchase of `key`, wherever the kid is by now, and once more, as Roblox may send it.
function Play.receipt(kid: Kid, key: ShopTypes.ProductKey)
	local id = `{kid.id}-{kid.h.clock:now()}`
	for _ = 1, 2 do
		table.insert(kid.receipts, kid.h.marketplace:receipt(kid.id, key, id))
	end
	Kid.note(kid, `receipt of {key}`)
end

return Play
