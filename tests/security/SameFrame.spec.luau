--!strict
-- Tests for a player who asks for the same thing twice in one frame (E09), each time as a new request:
-- its own opId and no time between them. The second one finds the first done and gets nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Actions = require(ReplicatedStorage.Shared.Infra.Net.Actions)
local TreadmillRules = require(ReplicatedStorage.Shared.Rules.TreadmillRules)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local GoodRequests = require(ReplicatedStorage.Tests.security.GoodRequests)
local Scene = require(ReplicatedStorage.Tests.security.Scene)
local Snapshot = require(ReplicatedStorage.Tests.security.Snapshot)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- What the second request of each action gets.
local SECOND: { [string]: string } = {
	CaptureFinish = "no_capture",
	CalmStart = "busy",
	SellBeast = "no_such_beast",
	ResolveFullPen = "nothing_waiting",
	DreamBed = "bed_taken",
	BuyUpgrade = "no_coins",
	PopBubble = "not_ready",
	BuyEnergyDrink = "no_coins",
	Rebirth = "needs_speed",
	CartRepair = "not_broken",
	BuyBiome = "already_open",
	BuyProduct = "busy",
	BuyPass = "busy",
	SecondChanceRequest = "busy",
	SecondChanceDecline = "no_window",
	ClaimCollectionReward = "already_claimed",
	ClaimSpeciesReward = "already_claimed",
	ClaimGoal = "wrong_goal",
	RedeemCode = "already_redeemed",
	BuyFromPeddler = "sold_out",
}
-- The ones that say how something is: asked again, they say it again.
local SAME: { [string]: true } = { CaptureStart = true, SetSettings = true, SetCompanion = true }

-- Of what the good request may do more than once, just enough for one.
local ONE: { [string]: PenSteps.Saved } = {
	SellBeast = { beasts = PenSteps.beasts(1, "meadow_common") },
	BuyUpgrade = { coins = UpgradeRules.price("Pen", 0) },
	BuyEnergyDrink = { coins = TreadmillRules.drinkPrice(0) },
}

local h: ServerHarness.Harness

beforeEach(function()
	-- As in Mayhem.spec: a long run without yielding is stopped.
	task.wait()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("The same request twice in one frame", function()
	it("is tried with every action that changes something", function()
		for name, action in Actions do
			local isTried = SECOND[name] ~= nil or SAME[name] == true
			expect({ name, isTried }).toEqual({ name, action.mutating })
		end
	end)

	for name, code in SECOND do
		it(`gives {name} once and answers {code} to the second`, function()
			local good = GoodRequests.byAction[name]
			local setup: Scene.Setup =
				{ saved = ONE[name] or good.saved, before = good.before, arrange = good.arrange }
			local scene = Scene.enter(h, setup)
			local args = good.arrange(scene)
			expect(ServerHarness.act(h, scene.session, name, args).ok).toBe(true)
			local after, writes = Snapshot.of(h), Snapshot.listen(h)

			local second = ServerHarness.act(h, scene.session, name, args)

			expect(second).toEqual({ ok = false, code = code })
			expect(Snapshot.of(h)).toEqual(after)
			expect(writes).toEqual({})
		end)
	end
end)

describe("A request that says how something is, twice in one frame", function()
	for name in SAME do
		it(`says {name} again and changes nothing more`, function()
			local good = GoodRequests.byAction[name]
			local scene = Scene.enter(h, good)
			local args = good.arrange(scene)
			expect(ServerHarness.act(h, scene.session, name, args).ok).toBe(true)
			local after = Snapshot.of(h)

			expect(ServerHarness.act(h, scene.session, name, args).ok).toBe(true)

			expect(Snapshot.of(h)).toEqual(after)
		end)
	end

	it("does not leave two holds: one capture ends both", function()
		local scene = Scene.enter(h, { arrange = Scene.none })
		local args = { beastId = Scene.sleeper(scene) }
		Scene.must(scene, "CaptureStart", args)
		Scene.must(scene, "CaptureStart", args)
		h.clock:advance(TripConfig.CaptureHoldSeconds)

		Scene.must(scene, "CaptureFinish", args)

		expect(h.ctx.Trip.cargoOf(scene.session)).toEqual({ args.beastId })
		expect(ServerHarness.act(h, scene.session, "CaptureFinish", args)).toEqual({
			ok = false,
			code = "no_capture",
		})
	end)
end)

describe("Two requests that want the same thing in one frame", function()
	it("give a beast to one of the two players who hold next to it", function()
		local scene = Scene.enter(h, { arrange = Scene.none })
		local args = { beastId = Scene.sleeper(scene) }
		CartSteps.teleport(h, scene.neighbour, CartSteps.spotOf(Scene.ATTACKER))
		Scene.must(scene, "CaptureStart", args)
		expect(ServerHarness.act(h, scene.neighbour, "CaptureStart", args).ok).toBe(true)
		h.clock:advance(10)

		local first = ServerHarness.act(h, scene.session, "CaptureFinish", args)
		local second = ServerHarness.act(h, scene.neighbour, "CaptureFinish", args)

		expect(first.ok).toBe(true)
		expect(second).toEqual({ ok = false, code = "not_available" })
		expect(h.ctx.Trip.cargoOf(scene.neighbour)).toEqual({})
	end)

	it("take the coins of a sale with the rebirth that follows it", function()
		local scene = Scene.enter(h, {
			saved = { coins = 1e9, speed = 1e6, beasts = PenSteps.beasts(1, "meadow_epic") },
			arrange = Scene.none,
		})
		local sale = { index = 1, species = "meadow_epic" }

		Scene.must(scene, "SellBeast", sale)
		Scene.must(scene, "Rebirth")

		expect(h.ctx.Wallet.balanceOf(scene.session)).toBe(0)
		expect(ServerHarness.act(h, scene.session, "SellBeast", sale)).toEqual({
			ok = false,
			code = "no_such_beast",
		})
	end)
end)
