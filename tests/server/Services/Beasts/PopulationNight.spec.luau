--!strict
-- Tests for Beasts, population, at night: no spot refills while it is night, and at dawn every empty one
-- does at once (spec 007, J1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local COMMON = "meadow_common"

local h: ServerHarness.Harness
local startsAt, endsAt = 0, 0

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot({ modules = { "PlayerSession", "Night", "Beasts" } })
	local night = NightRules.at(h.clock:now())
	startsAt, endsAt = night.startsAt, night.endsAt
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

local function goTo(at: number)
	ServerHarness.run(h, at - h.clock:now())
end

-- The sleeping beasts of `species`, in the order they were made.
local function sleeping(species: string): { Beast.Record }
	local found = {}
	for _, record in h.ctx.Beasts.all() do
		if record.species == species and record.state == "Sleeping" then
			table.insert(found, record)
		end
	end
	return found
end

describe("Beasts population at night", function()
	it("refills at dawn a spot that emptied 5 s before the night", function()
		goTo(startsAt - 5)
		h.ctx.Beasts.apply(sleeping(COMMON)[1].id, "Captured")
		goTo(endsAt - 0.5)
		expect(#sleeping(COMMON)).toBe(4)
		goTo(endsAt + 0.5)
		expect(#sleeping(COMMON)).toBe(5)
	end)

	it("keeps for the dawn a spot whose 45 s run out at night", function()
		goTo(startsAt - 40)
		h.ctx.Beasts.apply(sleeping(COMMON)[1].id, "Captured")
		goTo(endsAt - 0.5)
		expect(#sleeping(COMMON)).toBe(4)
		goTo(endsAt + 0.5)
		expect(#sleeping(COMMON)).toBe(5)
	end)

	it("refills together every spot that emptied during the night", function()
		goTo(startsAt + 5)
		h.ctx.Beasts.apply(sleeping(COMMON)[1].id, "Captured")
		h.ctx.Beasts.apply(sleeping("meadow_rare")[1].id, "Captured")
		goTo(endsAt + 0.5)
		expect({ #sleeping(COMMON), #sleeping("meadow_rare") }).toEqual({ 5, 2 })
	end)

	it("rolls the mutations of what is born with the factor of the night", function()
		local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
		local rolled = jest.spyOn(SpawnRules, "rollMutation").mockReturnValue(nil)
		h.ctx.Night.jump("Golden")
		h.ctx.Beasts.apply(sleeping(COMMON)[1].id, "Captured")
		ServerHarness.run(h, 60)
		expect(#sleeping(COMMON)).toBe(5)
		expect(rolled.mock.calls[#rolled.mock.calls][2]).toBe(3)
	end)

	it("refills by day 45 s after the capture, as ever", function()
		goTo(endsAt + 1)
		h.ctx.Beasts.apply(sleeping(COMMON)[1].id, "Captured")
		goTo(endsAt + 45.5)
		expect(#sleeping(COMMON)).toBe(4)
		goTo(endsAt + 46.5)
		expect(#sleeping(COMMON)).toBe(5)
	end)
end)
