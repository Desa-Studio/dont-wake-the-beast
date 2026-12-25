--!strict
-- Tests for what Analytics tells of how the first minutes go (spec 011, AD): how long each step of the tutorial
-- took and what a player was at when they left.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Analytics)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local GuardSteps = require(ReplicatedStorage.Tests.server.Services.GuardSteps)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Told = { value: number, fields: { string } }

local A = 8123456789
local ON_TREADMILL = Vector3.new(-161, 3, 12)
local RARE = "meadow_rare"

local h: ServerHarness.Harness

local function told(name: string): { Told }
	local found: { Told } = {}
	for _, entry in h.analytics.sent do
		local event = entry.event
		if event.kind == "custom" and event.name == name then
			table.insert(found, { value = event.value, fields = event.fields })
		end
	end
	return found
end

-- The player of `session` leaves; returns what was told of it.
local function leave(session: Context.Session): Told
	h.players:leave(session.player)
	local all = told("Left")
	expect(#all).toBe(1)
	return all[1]
end

beforeEach(function()
	jest.resetModules()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("How long a step takes", function()
	it("is told for each one, from when a new player sees the game", function()
		h = ServerHarness.boot()
		local _, session = PenSteps.seeded(h, A, { tutorialStep = 0 })
		ServerHarness.step(h, 40)
		h.ctx.Tutorial.StepDone:Fire(session, 1)
		ServerHarness.step(h, 25)
		h.ctx.Tutorial.StepDone:Fire(session, 2)
		expect(told("StepSeconds")).toEqual({
			{ value = 40, fields = { "Capture" } },
			{ value = 65, fields = { "Deliver" } },
		})
	end)

	it("is not told of who began another day", function()
		h = ServerHarness.boot()
		local _, session = PenSteps.seeded(h, A, { tutorialStep = 2 })
		h.ctx.Tutorial.StepDone:Fire(session, 3)
		expect(told("StepSeconds")).toEqual({})
	end)
end)

describe("What a player was at when they left", function()
	it("is the mother while she runs after them and a while later", function()
		h = GuardSteps.boot()
		local _, session = GuardSteps.take(h, A, RARE)
		GuardSteps.runUntil(h, "Run", 5)
		expect(leave(session).fields).toEqual({ "Mother", "Rebirth0" })

		ServerHarness.destroy(h)
		jest.resetModules()
		h = GuardSteps.boot()
		local _, later = GuardSteps.take(h, A, RARE)
		GuardSteps.getAway(h, later)
		h.ctx.Trip.cancel(later)
		ServerHarness.step(h, Config.StruckSeconds - 5)
		expect(leave(later).fields).toEqual({ "Mother", "Rebirth0" })
	end)

	it("is not a mother who left for another reason", function()
		h = GuardSteps.boot()
		local _, session = GuardSteps.take(h, A, RARE)
		h.ctx.Trip.cancel(session)
		ServerHarness.run(h, 1)
		expect(#told("Mother")).toBe(1)
		expect(leave(session).fields).toEqual({ "Walking", "Rebirth0" })
	end)

	it("is the beast that got away, for a while", function()
		for _, seconds in { 5, Config.StruckSeconds + 5 } do
			jest.resetModules()
			h = ServerHarness.boot()
			local _, session = PenSteps.seeded(h, A, { rebirths = 1, biomes = { "Swamp" } })
			CartSteps.capture(h, session, "swamp_common")
			CartSteps.untilAwake(h, session, 1)
			ServerHarness.step(h, seconds)
			local what = if seconds == 5 then "Escape" else "Walking"
			expect(leave(session).fields).toEqual({ what, "Rebirth1" })
			if seconds == 5 then
				ServerHarness.destroy(h)
			end
		end
	end)
end)

describe("What a player in peace was at when they left", function()
	it("is the beast in their arms or the treadmill, with how long they played", function()
		h = ServerHarness.boot()
		local player, session = PenSteps.seeded(h, A, { tutorialStep = 1 })
		ServerHarness.step(h, 90)
		PenSteps.carry(h, player, session)
		local carrying = leave(session)
		expect(carrying.fields).toEqual({ "Carrying", "Capture" })
		expect(carrying.value >= 90 and carrying.value < 100).toBe(true)

		ServerHarness.destroy(h)
		jest.resetModules()
		h = ServerHarness.boot()
		local _, runner = PenSteps.seeded(h, A, {})
		h.ctx.Movement.teleport(runner, CFrame.new(ON_TREADMILL))
		expect(ServerHarness.act(h, runner, "TreadmillMount", {}).ok).toBe(true)
		expect(leave(runner).fields).toEqual({ "Training", "Rebirth0" })
	end)

	it("is the loading for who never got in", function()
		h = ServerHarness.boot()
		local player = h.players:join(A)
		ServerHarness.step(h, 12)
		h.players:leave(player)
		expect(told("Left")).toEqual({ { value = 12, fields = { "Loading", "None" } } })
	end)
end)
