--!strict
-- Mayhem: two players whose clients ask for anything at any time, with a fixed seed: requests that make
-- sense and requests that do not, jumps across the map, deaths, players who leave and come back, receipts
-- that repeat and prompts that close. Mayhem.spec looks, after each step, at what must always hold.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Actions = require(ReplicatedStorage.Shared.Infra.Net.Actions)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Biome = require(ReplicatedStorage.Shared.Types.Biome)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local ShopTypes = require(ReplicatedStorage.Shared.Types.Shop)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CollectionSteps = require(ReplicatedStorage.Tests.server.Services.CollectionSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

type Harness = ServerHarness.Harness
type Session = Context.Session
type Args = { [string]: unknown }

export type Mayhem = {
	read h: Harness,
	read rng: Random,
	-- The two players, by their id: another Player each time one comes back.
	read players: { [number]: Player },
	-- How many times the server took each action.
	read taken: { [string]: number },
	-- What happened, the latest last, to tell how a test got there.
	read story: { string },
}

local IDS = { 8000000001, 8000000002 }
local GROUND = 3
-- Where they capture, far from every plot.
local MEADOW = Vector3.new(0, GROUND, -200)
-- What each player starts with: something of everything, so that most requests go through, and the second
-- one a full pen, a broken cart and a reward to claim.
local START: { [number]: PenSteps.Saved } = {
	[IDS[1]] = {
		coins = 2000000,
		speed = 30000,
		rebirths = 2,
		biomes = { "Swamp" },
		beasts = PenSteps.beasts(8, "meadow_rare"),
	},
	[IDS[2]] = {
		coins = 2000000,
		speed = 30000,
		rebirths = 2,
		cartBroken = true,
		biomes = { "Swamp" },
		beasts = PenSteps.beasts(10, "meadow_rare"),
		collection = CollectionSteps.meadow(),
	},
}
local PRODUCTS = { "SpeedX2", "SpeedX4", "SecondChance", "CoinsSmall", "InstantRepair" }
-- Made-up gift codes: the first two work and nobody has the last one.
local CODES = { "FAKEONE", "FAKETWO", "FAKENONE" }
local SPECIES = { "meadow_common", "meadow_rare", "meadow_epic", "swamp_common", "canyon_rare" }

local Mayhem = {}

Mayhem.IDS = IDS

local function pick<T>(m: Mayhem, list: { T }): T
	return list[m.rng:NextInteger(1, #list)]
end

local function sessionOf(m: Mayhem, id: number): Session
	return assert(m.h.ctx.PlayerSession.get(m.players[id]), "expected a session")
end

-- Both players enter a server where everything is for sale.
function Mayhem.start(h: Harness, seed: number): Mayhem
	for _, key in ShopTypes.ProductKeys do
		h.marketplace:sell(key)
	end
	for _, key in ShopTypes.PassKeys do
		h.marketplace:sell(key)
	end
	local endsAt = h.wallNow() + 86400
	h.giftCodes:publish({
		[CODES[1]] = { share = 1, endsAt = endsAt },
		[CODES[2]] = { chances = 1, endsAt = endsAt },
	})
	local players = {}
	for _, id in IDS do
		players[id] = PenSteps.seeded(h, id, START[id])
	end
	return { h = h, rng = Random.new(seed), players = players, taken = {}, story = {} }
end

-- An id of a beast: one near the player, any of the world, or one nobody has.
local function beastId(m: Mayhem, session: Session): string
	local position = m.h.ctx.Movement.positionOf(session) or Vector3.zero
	local all = m.h.ctx.Beasts.all()
	if #all == 0 or m.rng:NextNumber() < 0.1 then
		return "nobody"
	elseif m.rng:NextNumber() < 0.2 then
		return pick(m, all).id
	end
	table.sort(all, function(a: Beast.Record, b: Beast.Record): boolean
		return (a.position - position).Magnitude < (b.position - position).Magnitude
	end)
	return all[1].id
end

-- One beast of the pen as the client names it, at its place or at another.
local function penArgs(m: Mayhem, session: Session, first: number): Args
	local entries = m.h.ctx.Pen.entriesOf(session)
	local index = m.rng:NextInteger(first, math.max(1, #entries))
	local entry: Economy.PenEntry = entries[index] or { species = pick(m, SPECIES) }
	return { index = index, species = entry.species, mutation = entry.mutation, size = entry.size }
end

-- Arguments for `name` that its schema takes.
local function argsOf(m: Mayhem, session: Session, name: string): Args
	if name == "CaptureStart" or name == "CaptureFinish" then
		return { beastId = beastId(m, session) }
	elseif name == "CalmStart" then
		return if m.rng:NextNumber() < 0.5 then {} else { targetUserId = pick(m, IDS) }
	elseif name == "SprintSet" then
		return { on = m.rng:NextNumber() < 0.5 }
	elseif name == "SellBeast" then
		return penArgs(m, session, 1)
	elseif name == "ResolveFullPen" then
		return penArgs(m, session, 0)
	elseif name == "BuyUpgrade" then
		-- Reason: as plain texts, to choose one.
		return { name = pick(m, Economy.UpgradeNames :: { string }) }
	elseif name == "RedeemCode" then
		return { code = pick(m, CODES) }
	elseif name == "BuyBiome" then
		return { name = Biome.Names[m.rng:NextInteger(2, #Biome.Names)] }
	elseif name == "BuyProduct" then
		return {
			key = pick(m, { "SpeedX2", "SpeedX4", "CoinsSmall", "InstantRepair", "CalmRefill" }),
		}
	elseif name == "BuyPass" then
		return { key = pick(m, ShopTypes.PassKeys :: { string }) }
	elseif name == "PromptClosed" then
		return { key = pick(m, PRODUCTS), isPurchased = m.rng:NextNumber() < 0.5 }
	elseif name == "ClaimCollectionReward" then
		return { biome = pick(m, Biome.Names :: { string }) }
	elseif name == "ClaimSpeciesReward" then
		return { species = pick(m, SPECIES) }
	elseif name == "SetCompanion" then
		local entry = penArgs(m, session, 1)
		return { species = entry.species, mutation = entry.mutation }
	elseif name == "GiantCalm" then
		return { on = m.rng:NextNumber() < 0.5 }
	elseif name == "SetSettings" then
		return { music = m.rng:NextNumber() < 0.5 }
	elseif name == "ClaimGoal" then
		local profile = session.profile
		return { goal = if profile then math.min(profile.goalsDone + 1, 13) else 1 }
	end
	return {}
end

local NAMES: { string } = {}
for name in Actions do
	table.insert(NAMES, name)
end
table.sort(NAMES)

-- The player `id` sends `name`. Returns what they were told.
local function ask(m: Mayhem, id: number, name: string, args: Args): string
	local answer = ServerHarness.act(m.h, sessionOf(m, id), name, args)
	if answer.ok then
		m.taken[name] = (m.taken[name] or 0) + 1
	end
	return `{name}: {if answer.ok then "ok" else answer.code}`
end

local function request(m: Mayhem, id: number): string
	local name = pick(m, NAMES)
	return ask(m, id, name, argsOf(m, sessionOf(m, id), name))
end

-- Somewhere that matters, as the server moves a player who walked there.
local function walk(m: Mayhem, id: number): string
	local session = sessionOf(m, id)
	local plot = WorldLayout.plot(assert(m.h.ctx.World.plotOf(session), "expected a plot"))
	local places: { WorldLayout.Point } =
		{ plot.delivery.center, plot.plate.center, plot.treadmill, plot.spawn }
	local beast = m.h.ctx.Beasts.get(beastId(m, session))
	if beast and m.rng:NextNumber() < 0.6 then
		local beside: WorldLayout.Point = { x = beast.position.X, z = beast.position.Z + 2 }
		places = { beside }
	end
	local to = pick(m, places)
	m.h.ctx.Movement.teleport(session, CFrame.new(to.x, GROUND, to.z))
	return `walks to {to.x}, {to.z}`
end

-- The same without having walked: a character that shows up elsewhere.
local function jump(m: Mayhem, id: number): string
	local plot = WorldLayout.plot(m.rng:NextInteger(1, 8)).delivery.center
	ServerHarness.moveTo(m.h, m.players[id], Vector3.new(plot.x, GROUND, plot.z))
	return "jumps to a delivery zone"
end

local function die(m: Mayhem, id: number): string
	local player = m.players[id]
	if m.rng:NextNumber() < 0.7 then
		ServerHarness.die(m.h, player)
	end
	m.h.players:spawn(player)
	return "gets another character"
end

local function comeBack(m: Mayhem, id: number): string
	m.h.players:leave(m.players[id])
	m.players[id] = ServerHarness.enter(m.h, id, Vector3.new(0, GROUND, -200))
	return "leaves and comes back"
end

-- A receipt with an id out of a few, so that many repeat, or a prompt that closes, bought or not.
local function market(m: Mayhem, id: number): string
	local key = pick(m, PRODUCTS)
	if m.rng:NextNumber() < 0.5 then
		m.h.marketplace:closePrompt(m.players[id], key, m.rng:NextNumber() < 0.5)
		return `prompt of {key} closes`
	end
	local receipt = `r{id}-{key}-{m.rng:NextInteger(1, 6)}`
	-- Reason: every key of the list is a ProductKey.
	m.h.marketplace:receipt(id, key :: any, receipt)
	return `receipt {receipt}`
end

local function newBeast(m: Mayhem, id: number): string
	local at = m.h.ctx.Movement.positionOf(sessionOf(m, id)) or Vector3.zero
	return `{m.h.ctx.Beasts.spawn(pick(m, SPECIES), at + Vector3.new(0, 0, 2))} sleeps beside`
end

-- Takes what the player `id` carries somewhere: home, where a full pen asks for a choice; as far as a
-- Calm; or nowhere, until it wakes up and gets away.
local function carryOn(m: Mayhem, id: number): string
	local session = sessionOf(m, id)
	local dice = m.rng:NextNumber()
	if dice < 0.4 then
		local plot = WorldLayout.plot(assert(m.h.ctx.World.plotOf(session), "expected a plot"))
		local zone = plot.delivery.center
		m.h.ctx.Movement.teleport(session, CFrame.new(zone.x, GROUND, zone.z))
		ServerHarness.run(m.h, 0.4)
		return `home, {ask(m, id, "ResolveFullPen", penArgs(m, session, 0))}`
	elseif dice < 0.6 then
		ServerHarness.run(m.h, 3)
		return ask(m, id, "CalmStart", {})
	end
	-- A step at a time, so that the window it may open is still there.
	for _ = 1, 40 do
		ServerHarness.run(m.h, 2)
		if ask(m, id, "SecondChanceRequest", {}) == "SecondChanceRequest: ok" then
			return "asks for a Second Chance"
		end
	end
	return "waits"
end

-- A new beast beside the player is captured from the first request to the last, and carried on: at random
-- the steps hardly ever meet.
local function trip(m: Mayhem, id: number): string
	local session = sessionOf(m, id)
	m.h.ctx.Movement.teleport(session, CFrame.new(MEADOW))
	local beast = m.h.ctx.Beasts.spawn(pick(m, SPECIES), MEADOW + Vector3.new(0, 0, 2))
	local told = { ask(m, id, "CaptureStart", { beastId = beast }) }
	ServerHarness.run(m.h, TripConfig.CaptureHoldSeconds + 0.2)
	table.insert(told, ask(m, id, "CaptureFinish", { beastId = beast }))
	table.insert(told, carryOn(m, id))
	return `{beast}: {table.concat(told, ", ")}`
end

-- One thing more happens, to one of the two, and some time passes.
function Mayhem.step(m: Mayhem)
	local id, dice = pick(m, IDS), m.rng:NextNumber()
	local act = if dice < 0.08
		then trip
		elseif dice < 0.6 then request
		elseif dice < 0.78 then walk
		elseif dice < 0.82 then jump
		elseif dice < 0.85 then die
		elseif dice < 0.87 then comeBack
		elseif dice < 0.93 then market
		else newBeast
	table.insert(m.story, `{id}: {act(m, id)}`)
	ServerHarness.run(m.h, pick(m, { 0, 0, 0.05, 0.2, 0.5, 2, 2, 6 }))
end

return Mayhem
