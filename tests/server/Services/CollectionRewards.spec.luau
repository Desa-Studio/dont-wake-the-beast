--!strict
-- Tests for ClaimCollectionReward (decision D95): the four species of a biome pay once in a
-- lifetime. The server works out the coins; a refusal changes nothing, and nothing the player does
-- between the payment and the save pays twice or loses it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Collection)
local RefusalCodes = require(ReplicatedStorage.Shared.Infra.Net.RefusalCodes)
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
local ALREADY = { ok = false, code = "already_claimed" }
-- Long enough for PlayerStateSync to send again to the same player.
local SEND_SECONDS = 0.1
-- The frames a claim that waits gets to finish.
local MAX_FRAMES = 30

local h: ServerHarness.Harness
-- Every change of coins, as "<delta> <reason>".
local paid: { string }

local claim = CollectionSteps.claim

local function boot()
	-- The services keep their state in the module, so every boot loads a fresh copy: a new server.
	jest.resetModules()
	h = ServerHarness.boot()
	paid = {}
	h.ctx.Wallet.CoinsChanged:Connect(function(_session: Session, delta: number, reason)
		table.insert(paid, `{delta} {reason}`)
	end)
end

-- The player leaves, and comes back to another server with what this one saved.
local function moveServer(player: Player): (Player, Session)
	h.players:leave(player)
	local saved = PenSteps.saved(h, A)
	ServerHarness.destroy(h)
	boot()
	h.store:seed(PenSteps.keyOf(A), saved)
	local back, session = ServerHarness.enter(h, A, Vector3.new(0, 3, 0))
	ServerHarness.step(h, SEND_SECONDS)
	return back, session
end

-- A player who has the four of Meadow noted and nothing else.
local function withMeadow(): (Player, Session)
	return PenSteps.seeded(h, A, { collection = CollectionSteps.meadow() })
end

beforeEach(boot)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("ClaimCollectionReward", function()
	it("pays the reward of a biome once", function()
		expect(Config.Rewards.Meadow).toBe(5000)
		local player, session = withMeadow()
		local saveSoon = jest.spyOn(h.ctx.Persistence, "saveSoon")

		expect(claim(h, session, "Meadow")).toEqual({ ok = true, value = 5000 })
		ServerHarness.step(h, SEND_SECONDS)

		expect(h.ctx.Wallet.balanceOf(session)).toBe(5000)
		expect(CollectionSteps.viewOf(h, player).claimed).toEqual({ Meadow = true })
		expect(saveSoon).toHaveBeenCalledTimes(1)
		expect(claim(h, session, "Meadow")).toEqual(ALREADY)
		expect(h.ctx.Wallet.balanceOf(session)).toBe(5000)
		expect(paid).toEqual({ "5000 collection" })
		expect(saveSoon).toHaveBeenCalledTimes(1)
	end)
end)

describe("ClaimCollectionReward asked for twice", function()
	it("pays once for two claims in the same frame", function()
		local _, session = withMeadow()

		-- Each in its own thread, as two requests arrive: the second one would run inside any wait of
		-- the first, between the payment and the mark.
		local answers: { Context.ActionResult } = {}
		for index = 1, 2 do
			task.spawn(function()
				answers[index] = claim(h, session, "Meadow")
			end)
		end
		for _ = 1, MAX_FRAMES do
			if answers[1] and answers[2] then
				break
			end
			task.wait()
		end

		expect(answers).toEqual({ { ok = true, value = 5000 }, ALREADY })
		expect(paid).toEqual({ "5000 collection" })
	end)

	it("answers a repeated request as the first one and pays once", function()
		local _, session = withMeadow()

		local args = { biome = "Meadow" }
		local first, again = PenSteps.dispatchTwice(h, session, "ClaimCollectionReward", args)

		expect({ first.ok, again.ok }).toEqual({ true, true })
		expect(paid).toEqual({ "5000 collection" })
	end)

	it("pays after the last of the four is delivered", function()
		local three = CollectionSteps.meadow()
		three.meadow_uncommon = nil :: any
		local _, session = PenSteps.seeded(h, A, { collection = three })
		expect(claim(h, session, "Meadow")).toEqual({ ok = false, code = "incomplete" })

		CollectionSteps.deliver(h, session, "meadow_uncommon", "Golden")

		expect(claim(h, session, "Meadow")).toEqual({ ok = true, value = 5000 })
	end)
end)

describe("ClaimCollectionReward refused", function()
	it("refuses with three of four", function()
		local three = CollectionSteps.meadow()
		three.meadow_epic = nil :: any
		-- A Legendary and an unknown species of the biome do not make up for it.
		three.meadow_legendary = { Normal = true }
		three.meadow_dragon = { Normal = true }
		local player, session = PenSteps.seeded(h, A, { collection = three })
		local saveSoon = jest.spyOn(h.ctx.Persistence, "saveSoon")

		expect(claim(h, session, "Meadow")).toEqual({ ok = false, code = "incomplete" })
		ServerHarness.step(h, SEND_SECONDS)

		expect(paid).toEqual({})
		expect(CollectionSteps.viewOf(h, player).claimed).toEqual({})
		expect(saveSoon).never.toHaveBeenCalled()
	end)

	it("pays nothing for another biome or for one that does not exist", function()
		local _, session = withMeadow()

		expect(claim(h, session, "Swamp")).toEqual({ ok = false, code = "incomplete" })
		expect(claim(h, session, "Atlantis")).toEqual({ ok = false, code = "bad_request" })
		expect(ServerHarness.act(h, session, "ClaimCollectionReward", {})).toEqual({
			ok = false,
			code = "bad_request",
		})

		expect(paid).toEqual({})
	end)
end)

describe("ClaimCollectionReward that cannot be paid", function()
	it("stays shut for a session that is closing", function()
		local _, session = withMeadow()

		h.ctx.PlayerSession.markEnded(session)

		expect(claim(h, session, "Meadow")).toEqual({ ok = false, code = "not_ready" })
		expect(paid).toEqual({})
	end)

	it("keeps the reward when the wallet refuses", function()
		local _, session = withMeadow()
		local saveSoon = jest.spyOn(h.ctx.Persistence, "saveSoon")
		local refusal = { ok = false, code = "insufficient" }
		jest.spyOn(h.ctx.Wallet, "change").mockReturnValueOnce(refusal)

		expect(claim(h, session, "Meadow")).toEqual(refusal)
		expect(assert(session.profile, "expected a profile").collectionClaimed).toEqual({})
		expect(saveSoon).never.toHaveBeenCalled()

		expect(claim(h, session, "Meadow")).toEqual({ ok = true, value = 5000 })
		expect(h.ctx.Wallet.balanceOf(session)).toBe(5000)
	end)
end)

describe("ClaimCollectionReward codes", function()
	it("only answers codes that are in the list", function()
		local _, session = withMeadow()
		local listed = RefusalCodes.byAction.ClaimCollectionReward
		claim(h, session, "Meadow")

		for _, biome in { "Meadow", "Canyon" } do
			local answer = claim(h, session, biome)
			assert(not answer.ok, "expected a refusal")
			expect(table.find(listed, answer.code)).never.toBeNil()
		end
	end)
end)

describe("ClaimCollectionReward and the save", function()
	it("keeps the coins and the claim of a player who leaves right after", function()
		local player, session = withMeadow()
		claim(h, session, "Meadow")

		local _, back = moveServer(player)

		expect(h.ctx.Wallet.balanceOf(back)).toBe(5000)
		expect(claim(h, back, "Meadow")).toEqual(ALREADY)
		expect(h.ctx.Wallet.balanceOf(back)).toBe(5000)
	end)

	it("saves the coins and the claim together", function()
		local _, session = withMeadow()
		claim(h, session, "Meadow")
		-- The server dies here, with no last save: whatever the store has is both or neither.
		ServerHarness.run(h, 30)

		local saved = PenSteps.saved(h, A)

		expect({ saved.coins, saved.collectionClaimed }).toEqual({ 5000, { Meadow = true } })
	end)

	it("counts a claim whose save was refused", function()
		local Log = require(ReplicatedStorage.Shared.Infra.Log)
		local _, session = withMeadow()
		jest.spyOn(h.ctx.Persistence, "saveSoon").mockReturnValue(false)

		expect(claim(h, session, "Meadow")).toEqual({ ok = true, value = 5000 })

		expect(Log.counter("Collection", "save_failed")).toBe(1)
	end)

	it("keeps collection and claims through a rebirth and a new session", function()
		local fields = RebirthSteps.e14(h, { collection = CollectionSteps.meadow() })
		local player, session = RebirthSteps.enter(h, A, fields)
		assert(claim(h, session, "Meadow").ok, "expected the reward")
		local expected = CollectionSteps.meadow()
		expected.meadow_common.Golden = true

		assert(RebirthSteps.act(h, session, "Rebirth").ok, "expected a rebirth")
		expect(CollectionSteps.collectionOf(session)).toEqual(expected)
		expect(claim(h, session, "Meadow")).toEqual(ALREADY)

		local back, returned = moveServer(player)
		local view = { obtained = expected, claimed = { Meadow = true } }
		expect(CollectionSteps.viewOf(h, back)).toEqual(view)
		expect(claim(h, returned, "Meadow")).toEqual(ALREADY)
	end)
end)
