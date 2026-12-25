--!strict
-- Mayhem: two players whose clients ask for anything at any time, with a fixed seed: requests that make
-- sense and requests that do not, jumps across the map, deaths, players who leave and come back, receipts
-- that repeat and prompts that close. Mayhem.spec looks, after each step, at what must always hold.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local AnyRequest = require(ReplicatedStorage.Tests.security.AnyRequest)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CollectionSteps = require(ReplicatedStorage.Tests.server.Services.CollectionSteps)
local PeddlerSteps = require(ReplicatedStorage.Tests.server.Services.PeddlerSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

type Harness = ServerHarness.Harness
type Session = Context.Session
type Args = { [string]: unknown }

export type Mayhem = {
	read h: Harness,
	read rng: Random,
	-- Whom the requests may name.
	read ids: { number },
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
local PRODUCTS, SPECIES = AnyRequest.PRODUCTS, AnyRequest.SPECIES

local Mayhem = {}

Mayhem.IDS = IDS

local function pick<T>(m: Mayhem, list: { T }): T
	return AnyRequest.pick(m.rng, list)
end

local function sessionOf(m: Mayhem, id: number): Session
	return assert(m.h.ctx.PlayerSession.get(m.players[id]), "expected a session")
end

-- Both players enter a server where everything is for sale.
function Mayhem.start(h: Harness, seed: number): Mayhem
	AnyRequest.openShop(h)
	local players = {}
	for _, id in IDS do
		players[id] = PenSteps.seeded(h, id, START[id])
	end
	return { h = h, rng = Random.new(seed), ids = IDS, players = players, taken = {}, story = {} }
end

-- The player `id` sends `name`. Returns what they were told.
local function ask(m: Mayhem, id: number, name: string, args: Args): string
	local answer = ServerHarness.act(m.h, sessionOf(m, id), name, args)
	if answer.ok then
		m.taken[name] = (m.taken[name] or 0) + 1
	end
	return `{name}: {if answer.ok then "ok" else answer.code}`
end

local function request(m: Mayhem, id: number): string
	local name = pick(m, AnyRequest.NAMES)
	if name == "CartRepair" then
		-- One cart in each server is broken: by chance its player would hardly ever be home to ask for this.
		local session = sessionOf(m, id)
		local plot = WorldLayout.plot(assert(m.h.ctx.World.plotOf(session), "expected a plot"))
		m.h.ctx.Movement.teleport(session, CFrame.new(plot.spawn.x, GROUND, plot.spawn.z))
	elseif name == "BuyFromPeddler" then
		-- By chance nobody would ever be by his side.
		PeddlerSteps.toHim(m.h, sessionOf(m, id))
	end
	return ask(m, id, name, AnyRequest.argsOf(m, sessionOf(m, id), name))
end

-- Somewhere that matters, as the server moves a player who walked there.
local function walk(m: Mayhem, id: number): string
	local session = sessionOf(m, id)
	local plot = WorldLayout.plot(assert(m.h.ctx.World.plotOf(session), "expected a plot"))
	local places: { WorldLayout.Point } =
		{ plot.delivery.center, plot.plate.center, plot.treadmill, plot.spawn }
	local beast = m.h.ctx.Beasts.get(AnyRequest.beastId(m, session))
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
		return `home, {ask(m, id, "ResolveFullPen", AnyRequest.penArgs(m, session, 0))}`
	elseif dice < 0.6 then
		ServerHarness.run(m.h, 3)
		return ask(m, id, "CalmStart", {})
	end
	-- A step at a time, so that the window it may open is still there: they want a Second Chance, or do not.
	local answer = if dice < 0.75 then "SecondChanceDecline" else "SecondChanceRequest"
	for _ = 1, 40 do
		ServerHarness.run(m.h, 2)
		if ask(m, id, answer, {}) == `{answer}: ok` then
			return `answers the window with {answer}`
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

-- Trains until the first bubble and pops it: at random nobody stays that long.
local function train(m: Mayhem, id: number): string
	local session = sessionOf(m, id)
	local plot = WorldLayout.plot(assert(m.h.ctx.World.plotOf(session), "expected a plot"))
	m.h.ctx.Movement.teleport(session, CFrame.new(plot.treadmill.x, GROUND, plot.treadmill.z))
	local told = ask(m, id, "TreadmillMount", {})
	ServerHarness.run(m.h, Treadmill.Bubbles.Every + 0.5)
	return `{told}, {ask(m, id, "PopBubble", { bubble = 1 })}`
end

-- One thing more happens, to one of the two, and some time passes.
function Mayhem.step(m: Mayhem)
	local id, dice = pick(m, IDS), m.rng:NextNumber()
	local act = if dice < 0.08
		then trip
		elseif dice < 0.11 then train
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
