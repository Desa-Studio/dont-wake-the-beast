--!strict
-- Tests for Giant: one wakes up on the clock of the servers, once each time (spec 007, G1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local GiantRules = require(ReplicatedStorage.Shared.Rules.GiantRules)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local GiantSteps = require(ReplicatedStorage.Tests.server.Services.Giant.GiantSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local FIRST, SECOND = 8000000001, 8000000002

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Giant on the clock", function()
	it("wakes one up when GiantRules says, for everybody there is", function()
		local _, first = PenSteps.seeded(h, FIRST, {})
		local _, second = PenSteps.seeded(h, SECOND, {})
		local moment = GiantRules.at(h.clock:now())

		ServerHarness.step(h, moment.stirsAt - h.clock:now() - 1)
		expect(GiantSteps.told(h, first)).toBeNil()
		ServerHarness.step(h, 1)

		for _, session in { first, second } do
			local seen = GiantSteps.view(h, session)
			expect(seen.name).toBe(GiantRules.pick(moment.turn, {
				{ biomes = { "Meadow" }, walkSpeed = 16 },
			}))
			expect(seen.stirsAt).toBe(moment.stirsAt)
			expect(seen.wakesAt).toBe(moment.wakesAt)
			expect(seen.endsAt).toBe(moment.endsAt)
		end
	end)

	it("comes once in each turn", function()
		local _, session = PenSteps.seeded(h, FIRST, {})
		local moment = GiantRules.at(h.clock:now())
		ServerHarness.step(h, moment.stirsAt - h.clock:now())
		ServerHarness.run(h, moment.overAt - moment.stirsAt + 1)
		expect(GiantSteps.told(h, session)).toBeNil()
		ServerHarness.run(h, 60)
		expect(GiantSteps.told(h, session)).toBeNil()
	end)

	it("wakes nobody up on a server without players", function()
		ServerHarness.step(h, GiantRules.at(h.clock:now()).stirsAt - h.clock:now() + 1)
		expect(h.ctx.Giant.current()).toBeNil()
	end)
end)
