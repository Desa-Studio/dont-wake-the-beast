--!strict
-- Tests for Badges (spec 007, I1-T1): a player gets each badge once, soon after earning it, and nothing
-- that Roblox does wrong reaches the game.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Badges)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CollectionSteps = require(ReplicatedStorage.Tests.server.Services.CollectionSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)
local RebirthSteps = require(ReplicatedStorage.Tests.server.Services.RebirthSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local A = 8000000001

local h: ServerHarness.Harness
local Log: typeof(require(ReplicatedStorage.Shared.Infra.Log))

beforeEach(function()
	jest.resetModules()
	Log = require(ReplicatedStorage.Shared.Infra.Log)
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Badges.award", function()
	it("gives a badge once, however many times it is asked for", function()
		local _, session = PenSteps.seeded(h, A, {})
		for _ = 1, 3 do
			h.ctx.Badges.award(session, "GiantCalmed")
		end
		expect(h.badges.asked).toEqual({})
		ServerHarness.step(h, 0)
		h.ctx.Badges.award(session, "GiantCalmed")
		ServerHarness.step(h, 0)
		expect(h.badges.asked).toEqual({ "GiantCalmed" })
	end)

	it("does nothing for a badge that Roblox does not have, nor for a name nobody knows", function()
		h.badges.missing.GiantCalmed, h.badges.missing.Nonsense = true, true
		local _, session = PenSteps.seeded(h, A, {})
		h.ctx.Badges.award(session, "GiantCalmed")
		h.ctx.Badges.award(session, "Nonsense" :: any)
		ServerHarness.step(h, 0)
		expect(h.badges.asked).toEqual({})
		expect(h.badges.reads).toBe(0)
	end)
end)

describe("Badges.award to who has some, leaves or waits", function()
	it("does not ask for one the player already has", function()
		h.badges.owned[A] = { "GiantCalmed" }
		local _, session = PenSteps.seeded(h, A, {})
		h.ctx.Badges.award(session, "GiantCalmed")
		h.ctx.Badges.award(session, "FullPen")
		ServerHarness.step(h, 0)
		expect(h.badges.asked).toEqual({ "FullPen" })
		expect(h.badges.reads).toBe(1)
	end)

	it("asks for nothing once the player left", function()
		local player, session = PenSteps.seeded(h, A, {})
		h.ctx.Badges.award(session, "GiantCalmed")
		h.players:leave(player)
		h.ctx.Badges.award(session, "FullPen")
		ServerHarness.step(h, 0)
		expect(h.badges.asked).toEqual({})
	end)

	it("never waits: whoever asks goes on while Roblox does not answer", function()
		h.badges.awards = "hangs"
		local _, session = PenSteps.seeded(h, A, {})
		h.ctx.Badges.award(session, "GiantCalmed")
		h.ctx.Badges.award(session, "FullPen")
		ServerHarness.run(h, Config.RetrySeconds * 2)
		expect(h.badges.asked).toEqual({ "GiantCalmed" })
	end)
end)

describe("Badges when Roblox fails", function()
	it("tries again, and gives up after Attempts", function()
		h.badges.awards = "throws"
		local _, session = PenSteps.seeded(h, A, {})
		h.ctx.Badges.award(session, "GiantCalmed")
		ServerHarness.step(h, 0)
		expect(#h.badges.asked).toBe(1)
		ServerHarness.step(h, Config.RetrySeconds - 1)
		expect(#h.badges.asked).toBe(1)
		ServerHarness.run(h, Config.RetrySeconds * (Config.Attempts + 2))
		expect(#h.badges.asked).toBe(Config.Attempts)
		expect(Log.counter("Badges", "award_failed")).toBe(Config.Attempts)

		h.badges.awards = "works"
		h.ctx.Badges.award(session, "FullPen")
		ServerHarness.run(h, Config.RetrySeconds)
		expect(h.badges.owned[A]).toEqual({ "FullPen" })
	end)

	it("still gives it when Roblox does not say what the player has", function()
		h.badges.reading = "throws"
		local _, session = PenSteps.seeded(h, A, {})
		h.ctx.Badges.award(session, "GiantCalmed")
		ServerHarness.step(h, 0)
		expect(h.badges.owned[A]).toEqual({ "GiantCalmed" })
	end)
end)

describe("Badges of what the player does", function()
	it("comes with the first beast and with the first Crystal", function()
		local _, session = PenSteps.seeded(h, A, {})
		CollectionSteps.deliver(h, session, "meadow_common")
		expect(h.badges.owned[A]).toEqual({ "FirstBeast" })
		CollectionSteps.deliver(h, session, "meadow_common", "Crystal")
		expect(h.badges.owned[A]).toEqual({ "FirstBeast", "FirstCrystal" })
	end)

	it("comes with a rebirth", function()
		local function hasIt(): boolean
			for _, name in h.badges.owned[A] or {} do
				if name == "FirstRebirth" then
					return true
				end
			end
			return false
		end
		local _, session = RebirthSteps.enter(h, A, RebirthSteps.e14(h))
		expect(hasIt()).toBe(false)
		assert(RebirthSteps.act(h, session, "Rebirth").ok, "expected a rebirth")
		expect(hasIt()).toBe(true)
	end)

	it("comes with a biome", function()
		local _, session = PenSteps.seeded(h, A, {})
		expect(h.ctx.Biomes.open(session, "Swamp")).toBe(true)
		ServerHarness.step(h, 0)
		expect(h.badges.owned[A]).toEqual({ "OpenSwamp" })
	end)

	it("comes with a full pen", function()
		local beasts = PenSteps.beasts(9, "meadow_common")
		local _, session = PenSteps.seeded(h, A, { beasts = beasts })
		ServerHarness.step(h, 0)
		expect(h.badges.owned[A]).toEqual({ "FirstBeast" })
		CollectionSteps.deliver(h, session, "meadow_common")
		expect(h.badges.owned[A]).toEqual({ "FirstBeast", "FullPen" })
	end)
end)

describe("Badges of who enters", function()
	it("come for what was done before they existed", function()
		PenSteps.seeded(h, A, {
			rebirths = 2,
			biomes = { "Swamp" },
			collection = { meadow_legendary = { Normal = true } },
		})
		ServerHarness.step(h, 0)
		expect(h.badges.owned[A]).toEqual({
			"FirstBeast",
			"FirstRebirth",
			"OpenSwamp",
			"FirstLegendary",
		})
	end)
end)
