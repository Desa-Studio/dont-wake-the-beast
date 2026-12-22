--!strict
-- Tests for Moments: each thing worth celebrating is told once, and joining, selling from the pen
-- and losing a beast celebrate nothing. The last block plays with the services of the server, so
-- that what it reads in the state is what the server sends.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local EffectsConfig = require(ReplicatedStorage.Shared.Config.Effects)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- Reason: state messages are plain tables, as they cross the wire.
type Values = { [string]: any }

local COMMON = "meadow_common"
local RARE = "meadow_rare"
local USER_ID = 7101
-- The plot of the local player in the state.
local PLOT = 3

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
-- Every moment told, in order: its name and what it came with.
local told: { { unknown } }

local function send(values: Values, cleared: { string }?)
	local listener = assert(harness.stateListener, "expected ClientState to listen")
	listener({ values = values, cleared = cleared or {} })
end

local function pen(count: number, species: string): { Values }
	return PenSteps.beasts(count, species)
end

local function carried(id: string, species: string): Values
	return { id = id, species = species, value = 80, at = 0, rate = 1 }
end

local function levels(feeder: number, room: number): Values
	return { Pen = room, Feeder = feeder, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 }
end

-- The first message of the server: ten beasts, coins and two rebirths.
local function join()
	send({
		pen = pen(10, COMMON),
		coins = 5000,
		uncollected = { value = 300, at = 0, rate = 10 },
		upgrades = levels(2, 1),
		speed = 140,
		rebirths = 2,
		carts = 1,
		penCapacity = 14,
		biomes = { "Meadow" },
		plot = PLOT,
	})
end

-- Puts the local character `x` studs to the side of the middle of the plate of plot `plot`.
local function standByPlate(plot: number, x: number)
	local center = WorldLayout.plot(plot).plate.center
	harness.ownPosition = Vector3.new(center.x + x, 3, center.z)
end

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	told = {}
	local moments = ctx.Moments
	-- Reason: the signals differ in what they carry; each one is only listened to.
	local signals: { [string]: any } = {
		Captured = moments.Captured,
		Delivered = moments.Delivered,
		Collected = moments.Collected,
		Upgraded = moments.Upgraded,
		SpeedStep = moments.SpeedStep,
		Rebirthed = moments.Rebirthed,
	}
	for name, signal in signals do
		signal:Connect(function(...)
			table.insert(told, { name, ... })
		end)
	end
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

describe("Moments when the player joins", function()
	it("celebrates nothing when the player joins", function()
		join()

		expect(told).toEqual({})
	end)

	it("celebrates nothing when each key arrives in a message of its own", function()
		send({ rebirths = 2 })
		send({ speed = 5000 })
		send({ coins = 5000 })
		send({ uncollected = { value = 0, at = 0, rate = 0 } })
		send({ upgrades = levels(5, 5) })
		send({ trip = { carried("a", COMMON) } })
		send({ pen = pen(10, COMMON) })

		expect(told).toEqual({})
	end)
end)

describe("Moments of the cargo", function()
	it("tells a capture and then a delivery", function()
		join()

		send({ trip = { carried("a", RARE) } })
		expect(told).toEqual({ { "Captured", RARE } })

		-- The bars of the cargo change many times on the way home.
		send({ trip = { carried("a", RARE) } })
		local beasts = pen(10, COMMON)
		local large: Values = { species = RARE, size = "Large" }
		table.insert(beasts, large)
		send({ trip = {}, pen = beasts })
		expect(told).toEqual({ { "Captured", RARE }, { "Delivered", RARE, "Large" } })
	end)

	it("tells each beast of a cart that goes into the pen", function()
		join()
		send({ trip = { carried("a", COMMON), carried("b", COMMON) } })

		send({ trip = {}, pen = pen(12, COMMON) })

		expect(told).toEqual({
			{ "Captured", COMMON },
			{ "Captured", COMMON },
			{ "Delivered", COMMON },
			{ "Delivered", COMMON },
		})
	end)
end)

describe("Moments of what is not a delivery", function()
	it("does not take a sale for a delivery", function()
		join()

		send({
			pen = pen(9, COMMON),
			coins = 5060,
			uncollected = { value = 350, at = 5, rate = 9 },
		})

		expect(told).toEqual({})
	end)

	it("does not take a beast that got away for a delivery", function()
		join()
		send({ trip = { carried("a", RARE) } })
		table.clear(told)

		send({ trip = {} })

		expect(told).toEqual({})
	end)
end)

describe("Moments of a full pen", function()
	-- A Common waits in the arms for room in the full pen.
	local function wait()
		join()
		send({ trip = { carried("a", COMMON) }, fullPen = { species = COMMON } })
		table.clear(told)
	end

	it("takes a beast sold at the door for coins and not for a delivery", function()
		wait()

		send({ trip = {}, coins = 5060 }, { "fullPen" })

		-- The door is far from the plate, and the player is the one who sold it.
		expect(told).toEqual({ { "Collected", 60, true } })
	end)

	it("tells the delivery when a beast of the pen makes room for it", function()
		wait()

		-- The one sold was just like the one that came in: the pen reads the same.
		send({ trip = {}, coins = 5060, pen = pen(10, COMMON) }, { "fullPen" })

		expect(told).toEqual({ { "Delivered", COMMON } })
	end)

	it("tells nothing when the player walks away with the beast", function()
		wait()

		send({}, { "fullPen" })

		expect(told).toEqual({})
	end)
end)

describe("Moments of the coins", function()
	beforeEach(function()
		standByPlate(PLOT, 0)
	end)

	it("tells the coins of the plate once", function()
		join()

		send({ coins = 5350, uncollected = { value = 0.5, at = 5, rate = 10 } })
		send({ calmCharges = 2 })
		send({ coins = 5350 })

		expect(told).toEqual({ { "Collected", 350, true } })
	end)

	it("tells the coins of the plate even when they are spent at once", function()
		join()

		send({
			coins = 350,
			uncollected = { value = 0, at = 5, rate = 10 },
			upgrades = levels(3, 1),
		})

		expect(told).toEqual({ { "Upgraded", "Feeder" }, { "Collected", 350, true } })
	end)

	it("does not take coins that were bought for those of the plate", function()
		join()

		send({ coins = 15000 })

		expect(told).toEqual({})
	end)

	it("leaves out of the plate the coins bought in the same message", function()
		join()

		send({ coins = 15350, uncollected = { value = 0, at = 5, rate = 10 } })

		expect(told).toEqual({ { "Collected", 350, true } })
	end)
end)

describe("Moments of who collects", function()
	-- The plate empties while the player stands `x` studs to the side of the plate of `plot`.
	local function collectAt(plot: number, x: number)
		join()
		standByPlate(plot, x)
		send({ coins = 5350, uncollected = { value = 0, at = 5, rate = 10 } })
	end

	it("says that Auto Collect brought the coins to a player who is away", function()
		collectAt(PLOT, 200)

		expect(told).toEqual({ { "Collected", 350, false } })
	end)

	it("still counts a player who ran over the plate before the news came", function()
		collectAt(PLOT, 3 + EffectsConfig.PlateStuds - 1)

		expect(told).toEqual({ { "Collected", 350, true } })
	end)

	it("does not count the plate of another player", function()
		collectAt(PLOT + 1, 0)

		expect(told).toEqual({ { "Collected", 350, false } })
	end)

	it("does not count a player without a character", function()
		join()
		harness.ownPosition = nil

		send({ coins = 5350, uncollected = { value = 0, at = 5, rate = 10 } })

		expect(told).toEqual({ { "Collected", 350, false } })
	end)
end)

describe("Moments of the progress", function()
	it("tells one rebirth and no upgrade when a rebirth resets everything", function()
		join()

		send({
			rebirths = 3,
			speed = 0,
			coins = 0,
			uncollected = { value = 0, at = 5, rate = 10 },
			upgrades = levels(0, 1),
		})

		expect(told).toEqual({ { "Rebirthed", 3 } })
	end)

	it("tells each Speed mark once", function()
		join()

		send({ speed = 160 })
		send({ speed = 170 })
		expect(told).toEqual({ { "SpeedStep", 150 } })

		send({ speed = 1200 })
		expect(told).toEqual({ { "SpeedStep", 150 }, { "SpeedStep", 500 }, { "SpeedStep", 1000 } })
	end)

	it("lives with a broken state", function()
		join()

		send({
			pen = 5,
			trip = { "a", 7 },
			coins = "many",
			uncollected = { value = "x" },
			upgrades = { Feeder = "x" },
			speed = 0 / 0,
			rebirths = {},
			fullPen = true,
		})

		expect(told).toEqual({})
	end)
end)

-- The services of the server, for the last block, and how many messages the client has read already.
local h: ServerHarness.Harness
local read = 0

-- Lets the server send what it has and hands it to the client.
local function sync(player: Player)
	ServerHarness.run(h, 0.4)
	local messages = h.sent[player] or {}
	for index = read + 1, #messages do
		-- Reason: the harness's transport only takes state messages.
		local message = messages[index] :: { values: Values, cleared: { string } }
		send(message.values, message.cleared)
	end
	read = #messages
end

describe("Moments with the services of the server", function()
	beforeEach(function()
		h = ServerHarness.boot()
		read = 0
	end)

	afterEach(function()
		ServerHarness.destroy(h)
	end)

	it("follows a player from the first capture to the plate", function()
		local player, session = PenSteps.seeded(h, USER_ID, {})
		sync(player)
		expect(told).toEqual({})

		PenSteps.carry(h, player, session)
		sync(player)
		PenSteps.home(h, player, session)
		sync(player)
		expect(told).toEqual({ { "Captured", COMMON }, { "Delivered", COMMON } })

		table.clear(told)
		ServerHarness.run(h, 20)
		local plot = ctx.ClientState.get("plot")
		assert(type(plot) == "number", "expected the server to send the plot")
		standByPlate(plot, 0)
		PenSteps.onPlate(h, player)
		sync(player)
		expect(told).toEqual({ { "Collected", h.ctx.Wallet.balanceOf(session), true } })
	end)

	it("tells a door sale from a beast that takes the place of another", function()
		local beasts = PenSteps.beasts(10, COMMON)
		local player, session = PenSteps.seeded(h, USER_ID, { beasts = beasts })
		for _, index in { 0, 4 } do
			PenSteps.carryHome(h, player, session)
			sync(player)
			table.clear(told)
			local args = { index = index, species = COMMON }
			assert(ServerHarness.act(h, session, "ResolveFullPen", args).ok, "expected a sale")
			sync(player)
			expect(told).toEqual(
				if index == 0 then { { "Collected", 60, true } } else { { "Delivered", COMMON } }
			)
		end
	end)
end)
