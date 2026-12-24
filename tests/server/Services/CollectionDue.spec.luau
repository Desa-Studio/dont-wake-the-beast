--!strict
-- Tests for ClaimSpeciesReward (spec 007): each species and each mutation a player delivers for the
-- first time leaves a minute of what it makes, collected once and never lost on the way out.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CollectionSteps = require(ReplicatedStorage.Tests.server.Services.CollectionSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local A = 8000000001
-- A Snorehorn makes 8 coins per second.
local RARE = "meadow_rare"
local ALREADY = { ok = false, code = "already_claimed" }
-- Long enough for PlayerStateSync to send again to the same player.
local SEND_SECONDS = 0.1

local h: ServerHarness.Harness
-- Every change of coins of the collection, as "<delta> <reason>".
local paid: { string }

local function boot()
	-- The services keep their state in the module, so every boot loads a fresh copy: a new server.
	jest.resetModules()
	h = ServerHarness.boot()
	paid = {}
	h.ctx.Wallet.CoinsChanged:Connect(function(_session: Session, delta: number, reason)
		if reason == "collection" then
			table.insert(paid, `{delta} {reason}`)
		end
	end)
end

local function claim(session: Session, species: string): Context.ActionResult
	return ServerHarness.act(h, session, "ClaimSpeciesReward", { species = species })
end

-- What the profile of `session` says it is owed.
local function dueOf(session: Session): unknown
	return assert(session.profile, "expected a loaded profile").collectionDue
end

beforeEach(boot)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("The reward of a new species", function()
	it("waits from the first delivery and pays once", function()
		local player, session = PenSteps.seeded(h, A, {})
		CollectionSteps.deliver(h, session, RARE)

		expect(dueOf(session)).toEqual({ [RARE] = { Normal = true } })
		expect(ServerHarness.lastState(h, player, "collectionDue")).toEqual({
			[RARE] = { Normal = true },
		})
		expect(claim(session, RARE)).toEqual({ ok = true, value = 480 })
		ServerHarness.step(h, SEND_SECONDS)

		expect(ServerHarness.lastState(h, player, "collectionDue")).toEqual({})
		expect(claim(session, RARE)).toEqual(ALREADY)
		expect(paid).toEqual({ "480 collection" })
	end)

	it("does not come back with another of the same, and does with a mutation", function()
		local _, session = PenSteps.seeded(h, A, {})
		CollectionSteps.deliver(h, session, RARE)
		claim(session, RARE)

		CollectionSteps.deliver(h, session, RARE)
		expect(claim(session, RARE)).toEqual(ALREADY)

		CollectionSteps.deliver(h, session, RARE, "Golden")
		expect(claim(session, RARE)).toEqual({ ok = true, value = 960 })
		expect(paid).toEqual({ "480 collection", "960 collection" })
	end)

	it("refuses a species the player never delivered or the game does not have", function()
		local _, session = PenSteps.seeded(h, A, {})
		for _, species in { "meadow_epic", "moon_common" } do
			expect(claim(session, species)).toEqual({ ok = false, code = "incomplete" })
		end
		expect(paid).toEqual({})
	end)
end)

describe("The reward of a new species that waits", function()
	it("is there after a change of server, and once paid is not", function()
		local player, session = PenSteps.seeded(h, A, {})
		CollectionSteps.deliver(h, session, RARE)
		CollectionSteps.deliver(h, session, "meadow_uncommon")
		claim(session, RARE)

		h.players:leave(player)
		local saved = PenSteps.saved(h, A)
		ServerHarness.destroy(h)
		boot()
		h.store:seed(PenSteps.keyOf(A), saved)
		local back, again = ServerHarness.enter(h, A, Vector3.new(0, 3, 0))
		ServerHarness.step(h, SEND_SECONDS)

		local waiting = { meadow_uncommon = { Normal = true } }
		expect(ServerHarness.lastState(h, back, "collectionDue")).toEqual(waiting)
		expect(claim(again, RARE)).toEqual(ALREADY)
		expect(claim(again, "meadow_uncommon").ok).toBe(true)
	end)

	it("pays once for two claims in the same frame", function()
		local _, session = PenSteps.seeded(h, A, {
			collection = { [RARE] = { Normal = true } },
			collectionDue = { [RARE] = { Normal = true } },
		})
		local answers: { Context.ActionResult } = {}
		for index = 1, 2 do
			task.spawn(function()
				answers[index] = claim(session, RARE)
			end)
		end
		task.wait()

		expect(answers).toEqual({ { ok = true, value = 480 }, ALREADY })
		expect(paid).toEqual({ "480 collection" })
	end)
end)

describe("The reward of a new species and what goes wrong", function()
	it("does not come back for the beasts of the pen when the collection was lost", function()
		local _, session = PenSteps.seeded(h, A, {
			beasts = { { species = RARE } },
			collection = {},
			collectionDue = {},
		})

		expect(h.ctx.Collection.has(session, RARE)).toBe(true)
		expect(dueOf(session)).toEqual({})
		expect(claim(session, RARE)).toEqual(ALREADY)
	end)

	it("stays when Wallet does not pay", function()
		local _, session = PenSteps.seeded(h, A, {
			collection = { [RARE] = { Normal = true } },
			collectionDue = { [RARE] = { Normal = true } },
		})
		local refusal = { ok = false, code = "not_ready" }
		jest.spyOn(h.ctx.Wallet, "change").mockReturnValue(refusal)

		expect(claim(session, RARE)).toEqual(refusal)
		expect(dueOf(session)).toEqual({ [RARE] = { Normal = true } })
	end)
end)
