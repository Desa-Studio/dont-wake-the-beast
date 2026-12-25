--!strict
-- Tests for Pajamas: the server says on each Player whether they wear the pajamas of their first rebirth, for
-- every client to dress them (spec 012, AL).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Pajamas)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local A = 8000000001
local OFF = { sound = true, music = true, effects = "Auto", pajamas = false }

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

local function worn(player: Player): unknown
	return player:GetAttribute(Config.Attribute)
end

describe("Who wears the pajamas", function()
	it("is nobody who never rebirthed", function()
		expect(worn(PenSteps.seeded(h, A, {}))).toBe(false)
	end)

	it("is who rebirthed before, as soon as they enter", function()
		expect(worn(PenSteps.seeded(h, A, { rebirths = 1 }))).toBe(true)
		expect(worn(PenSteps.seeded(h, A + 1, { rebirths = 4 }))).toBe(true)
	end)

	it(
		"is not told of a player whose profile has not come: nobody cheers what they already had",
		function()
			h.store:seed(PenSteps.keyOf(A), PenSteps.profile({ rebirths = 1 }))
			local player = h.players:join(A)
			expect(worn(player)).toBeNil()

			h.store:answer()
			ServerHarness.run(h, 0.2)

			expect(worn(player)).toBe(true)
		end
	)

	it("is not who took them off another day", function()
		expect(worn(PenSteps.seeded(h, A, { rebirths = 1, settings = OFF }))).toBe(false)
	end)

	it("is who rebirths, at that moment, and nobody else", function()
		local player, session = PenSteps.seeded(h, A, { speed = 2000, coins = 20000 })
		local other = PenSteps.seeded(h, A + 1, {})

		expect(ServerHarness.act(h, session, "Rebirth", {}).ok).toBe(true)

		expect(worn(player)).toBe(true)
		expect(worn(other)).toBe(false)
	end)
end)

describe("The switch of the pajamas", function()
	it("takes them off and puts them on again, and stays that way", function()
		local player, session = PenSteps.seeded(h, A, { rebirths = 1 })

		expect(ServerHarness.act(h, session, "SetSettings", { pajamas = false }).ok).toBe(true)
		expect(worn(player)).toBe(false)
		ServerHarness.act(h, session, "SetSettings", { pajamas = true })
		expect(worn(player)).toBe(true)
		ServerHarness.act(h, session, "SetSettings", { pajamas = false })
		h.players:leave(player)

		expect(PenSteps.saved(h, A).settings.pajamas).toBe(false)
	end)

	it("gives nothing to who has not earned them", function()
		local player, session = PenSteps.seeded(h, A, {})

		ServerHarness.act(h, session, "SetSettings", { pajamas = true })

		expect(worn(player)).toBe(false)
	end)

	it("is not touched by another setting", function()
		local player, session = PenSteps.seeded(h, A, { rebirths = 1 })

		ServerHarness.act(h, session, "SetSettings", { sound = false })

		expect(worn(player)).toBe(true)
	end)

	it("takes nothing that is not true or false", function()
		local player, session = PenSteps.seeded(h, A, { rebirths = 1 })

		expect(ServerHarness.act(h, session, "SetSettings", { pajamas = "off" :: any }).ok).toBe(
			false
		)

		expect(worn(player)).toBe(true)
	end)
end)
