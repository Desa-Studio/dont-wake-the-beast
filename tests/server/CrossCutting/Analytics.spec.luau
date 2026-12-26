--!strict
-- Tests for Analytics (decision D91): what happens in the game reaches the sink as the events of
-- AnalyticsMap, without a word about who the player is, and a sink that fails or never answers
-- changes nothing for anybody. The economy events that are added up are in AnalyticsBatch.spec.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Signal = require(ReplicatedStorage.Packages.Signal)
local Config = require(ReplicatedStorage.Shared.Config.Analytics)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local Analytics = require(ReplicatedStorage.Shared.Types.Analytics)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Goal = require(ReplicatedStorage.Shared.Types.Goal)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local HarnessModules = require(ReplicatedStorage.Tests.server.HarnessModules)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)
local RebirthSteps = require(ReplicatedStorage.Tests.server.Services.RebirthSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

-- An id that no price, balance or step of the game can be mistaken for.
local USER_ID = 8123456789
local LAST_STEP = 7
-- Every biome bought, so that a beast of any of them can be captured.
local OPEN = { "Swamp", "Canyon" }

local h: ServerHarness.Harness
local stepDone: Packages.Signal<Session, number>
local Log: typeof(require(ReplicatedStorage.Shared.Infra.Log))

-- A tutorial that moves only when a test says so: which facts move the real one is not the matter
-- of this spec.
local function tutorialDouble(): Lifecycle.Module
	stepDone = Signal.new()
	local double: Context.TutorialService = {
		name = "Tutorial",
		init = function(_context: Context.ServerContext) end,
		start = function() end,
		stepOf = function(_session: Session): number
			return 0
		end,
		follows = function(_session: Session): "steps" | "golden" | nil
			return nil
		end,
		layNear = function(_session: Session, _lay: Goal.Lay): string?
			return nil
		end,
		StepDone = stepDone,
	}
	return double
end

-- The events of `kind` the sink was sent, in order; with `name`, only the custom ones of that name.
local function sent(kind: string, name: string?): { Analytics.Event }
	local events = {}
	for _, entry in h.analytics.sent do
		local event = entry.event
		local named = name == nil or (event.kind == "custom" and event.name == name)
		if event.kind == kind and named then
			table.insert(events, event)
		end
	end
	return events
end

-- Puts a sink that never answers in place of the one of the harness. Returns what tells how many
-- events it was asked to send.
local function useStuckSink(): () -> number
	local asked = 0
	local stuck: Analytics.Sink = {
		send = function(_player: Player, _event: Analytics.Event)
			asked += 1
			coroutine.yield()
		end,
	}
	-- Reason: the harness has no sink that waits; Analytics reads this field at every event.
	local deps = h.ctx.deps :: any
	deps.analytics = stuck
	return function(): number
		return asked
	end
end

-- The player of `session` walks through all that Analytics follows: the funnel, a trip home, a beast
-- that gets away, a sale, a collect and a rebirth.
local function playAll(player: Player, session: Session)
	for done = 0, LAST_STEP do
		stepDone:Fire(session, done)
	end
	PenSteps.carryHome(h, player, session)
	-- Out of the delivery zone first: a bar loaded while the zone still holds them never falls.
	PenSteps.away(h, session)
	CartSteps.capture(h, session, "swamp_common")
	CartSteps.untilAwake(h, session, 1)
	PenSteps.onPlate(h, player)
	assert(h.ctx.Pen.sell(session, 1, h.ctx.Pen.entriesOf(session)[1]).ok, "expected a sale")
	h.ctx.Rebirth.grant(session)
	h.players:leave(player)
end

beforeEach(function()
	jest.resetModules()
	Log = require(ReplicatedStorage.Shared.Infra.Log)
	local modules: { string | Lifecycle.Module } = {}
	for _, name in HarnessModules.BOOT_ORDER do
		table.insert(modules, if name == "Tutorial" then tutorialDouble() else name)
	end
	h = ServerHarness.boot({ modules = modules })
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Analytics of the progress", function()
	it("logs each step of the tutorial once", function()
		local _, session = PenSteps.seeded(h, USER_ID, { tutorialStep = 0 })
		for done = 0, LAST_STEP do
			stepDone:Fire(session, done)
		end

		expect(sent("step")).toEqual({
			{ kind = "step", step = 1, name = "Start" },
			{ kind = "step", step = 2, name = "Capture" },
			{ kind = "step", step = 3, name = "Deliver" },
			{ kind = "step", step = 4, name = "Collect" },
			{ kind = "step", step = 5, name = "Uncommon" },
			{ kind = "step", step = 6, name = "Train" },
			{ kind = "step", step = 7, name = "Rare" },
			{ kind = "step", step = 8, name = "Upgrade" },
		})
	end)

	it("logs a rebirth with its number", function()
		local _, session = RebirthSteps.enter(h, USER_ID, RebirthSteps.e14(h))
		assert(RebirthSteps.act(h, session, "Rebirth").ok, "expected a rebirth")

		expect(sent("custom", "Rebirth")).toEqual({
			{ kind = "custom", name = "Rebirth", value = 1, fields = { "1" } },
		})
		expect(sent("economy")).toEqual({
			{
				kind = "economy",
				flow = "Sink",
				amount = 20500,
				balance = 0,
				transaction = "Gameplay",
				sku = "Rebirth",
			},
		})
	end)
end)

describe("Analytics of a trip", function()
	it("logs how a trip ended and where", function()
		local player, session = PenSteps.seeded(h, USER_ID, { biomes = OPEN })
		PenSteps.carryHome(h, player, session)
		CartSteps.capture(h, session, "swamp_common")
		h.ctx.Trip.cancel(session)
		CartSteps.capture(h, session, "canyon_common")
		-- What they carry stays behind after the session is closed: the biome is still known.
		h.players:leave(player)

		expect(sent("custom", "TripEnd")).toEqual({
			{
				kind = "custom",
				name = "TripEnd",
				value = 1,
				fields = { "delivered", "Meadow", "0" },
			},
			{
				kind = "custom",
				name = "TripEnd",
				value = 1,
				fields = { "cancelled", "Swamp", "0" },
			},
			{ kind = "custom", name = "TripEnd", value = 1, fields = { "lost", "Canyon", "0" } },
		})
	end)

	it("logs how many times each trip was hit, and starts again with the next", function()
		local player, session = PenSteps.seeded(h, USER_ID, { biomes = OPEN })
		local function hitTimes(count: number)
			for _ = 1, count do
				h.ctx.Hazards.bump(session, "pothole")
			end
		end
		CartSteps.capture(h, session)
		hitTimes(1)
		h.ctx.Hazards.bump(session, "jump")
		CartSteps.home(h, session)
		CartSteps.capture(h, session)
		hitTimes(3)
		h.players:leave(player)

		local fields = {}
		for _, event in sent("custom", "TripEnd") do
			table.insert(fields, (event :: any).fields)
		end
		expect(fields).toEqual({ { "delivered", "Meadow", "2" }, { "lost", "Meadow", "3" } })
	end)
end)

describe("Analytics of a beast that wakes up", function()
	it("logs a breakout with its biome", function()
		local _, session = PenSteps.seeded(h, USER_ID, { biomes = OPEN })
		CartSteps.capture(h, session, "swamp_common")
		CartSteps.untilAwake(h, session, 1)

		expect(sent("custom", "Breakout")).toEqual({
			{ kind = "custom", name = "Breakout", value = 1, fields = { "Swamp" } },
		})
		expect(#sent("custom", "TripEnd")).toBe(1)
	end)
end)

-- Every word an event may carry: names of the game. A number may only be a count, a price or a step.
local WORDS = {
	"step Start Capture Deliver Collect Uncommon Train Rare Upgrade",
	"economy Source Sink Gameplay Shop IAP SellBeast",
	"custom TripEnd Breakout Rebirth delivered lost cancelled Meadow Swamp Canyon 0 1",
	"StepSeconds Left Escape Rebirth1",
}

-- Adds to `into` every text and number in `value`, however deep.
local function flatten(value: unknown, into: { unknown })
	if type(value) == "table" then
		for _, inner in value do
			flatten(inner, into)
		end
	else
		table.insert(into, value)
	end
end

-- What the sink was sent that is no word of the game, or that holds the name or the id of `player`.
local function strangeIn(player: Player): { string }
	local known = string.split(table.concat(WORDS, " "), " ")
	local values: { unknown } = {}
	for _, entry in h.analytics.sent do
		flatten(entry.event, values)
	end
	local strange = {}
	for _, value in values do
		local text = tostring(value)
		local isKnown = type(value) == "number" or table.find(known, text) ~= nil
		local names = text:find(tostring(USER_ID), 1, true) or text:find(player.Name, 1, true)
		if not isKnown or names then
			table.insert(strange, text)
		end
	end
	return strange
end

describe("Analytics and the player", function()
	it("sends nothing that names the player", function()
		local player, session = PenSteps.seeded(h, USER_ID, { biomes = OPEN, uncollected = 500 })
		playAll(player, session)

		expect(strangeIn(player)).toEqual({})
		-- One of each kind at least, so the check above looked at all of them.
		expect(#sent("step")).toBe(8)
		expect(#sent("custom", "TripEnd")).toBe(2)
		expect(#sent("custom", "Breakout")).toBe(1)
		expect(#sent("custom", "Rebirth")).toBe(1)
		expect(#sent("custom", "StepSeconds")).toBe(7)
		expect(#sent("custom", "Left")).toBe(1)
		expect(#sent("economy")).toBe(2)
	end)
end)

describe("Analytics with a sink that fails", function()
	it("keeps going when the sink throws", function()
		local player, session = PenSteps.seeded(h, USER_ID, { biomes = OPEN, uncollected = 500 })
		h.analytics:breakSend()
		playAll(player, session)

		-- The sale and the collect paid, the rebirth counted, and the profile was saved on the way out.
		local saved = PenSteps.saved(h, USER_ID)
		expect(saved.coins > 500).toBe(true)
		expect(saved.rebirths).toBe(1)
		expect(saved.beasts).toEqual({})
		-- Eight steps and how long seven of them took, two ends of a trip, a breakout, a sale, a rebirth, the
		-- collects and the leave.
		expect(Log.counter("Analytics", "send_failed")).toBe(22)
	end)

	it("makes nobody wait for a sink that never answers", function()
		local asked = useStuckSink()
		local player, session = PenSteps.seeded(h, USER_ID, { biomes = OPEN, uncollected = 500 })
		local other, otherSession =
			PenSteps.seeded(h, USER_ID + 1, { biomes = OPEN, uncollected = 500 })
		playAll(player, session)
		playAll(other, otherSession)

		expect(asked()).toBe(44)
		for _, userId in { USER_ID, USER_ID + 1 } do
			local saved = PenSteps.saved(h, userId)
			expect(saved.coins > 500).toBe(true)
			expect(saved.rebirths).toBe(1)
			expect(h.store:active(PenSteps.keyOf(userId))).toBeNil()
		end
	end)

	it("sends the collects of everybody although the sink is stuck with one", function()
		for index = 1, 3 do
			local player = PenSteps.seeded(h, USER_ID + index, { uncollected = 500 })
			PenSteps.onPlate(h, player)
		end
		local asked = useStuckSink()
		ServerHarness.step(h, Config.BatchSeconds)

		expect(asked()).toBe(3)
	end)
end)
