--!strict
-- Tests for a player who leaves halfway and comes back (E09): nothing is there twice, nothing is paid
-- twice, and going in and out makes no more coins than staying.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local GoodRequests = require(ReplicatedStorage.Tests.security.GoodRequests)
local Scene = require(ReplicatedStorage.Tests.security.Scene)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Scene = Scene.Scene
type Session = Context.Session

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

-- The attacker leaves and enters again, on this server. Returns the new session.
local function again(scene: Scene): Session
	h.players:leave(scene.player)
	local _, session = ServerHarness.enter(h, Scene.ATTACKER, Vector3.new(0, 3, -200))
	return session
end

local function profileOf(session: Session): { [string]: any }
	-- Reason: read by the names of its fields.
	return assert(session.profile, "expected a profile") :: any
end

describe("A player who leaves with a beast in the arms", function()
	it("comes back with empty arms, and the beast is in the world once", function()
		local scene = Scene.enter(h, { arrange = Scene.none })
		local beastId = CartSteps.capture(h, scene.session)

		local session = again(scene)

		expect(h.ctx.Trip.cargoOf(session)).toEqual({})
		expect(h.ctx.Pen.countOf(session)).toBe(0)
		expect(assert(h.ctx.Beasts.get(beastId)).state).toBe("Loose")
	end)

	it("gets neither the coins nor the place of the one that waited at a full pen", function()
		local good = GoodRequests.byAction.ResolveFullPen
		local scene = Scene.enter(h, good)
		good.arrange(scene)
		local coins = h.ctx.Wallet.balanceOf(scene.session)

		local session = again(scene)
		PenSteps.flush(h)

		local args = { index = 0, species = "meadow_common" }
		expect(ServerHarness.act(h, session, "ResolveFullPen", args).ok).toBe(false)
		expect(h.ctx.Pen.countOf(session)).toBe(10)
		expect(h.ctx.Wallet.balanceOf(session)).toBe(coins)
	end)

	it("comes back without the escape window they left open", function()
		local good = GoodRequests.byAction.SecondChanceRequest
		local scene = Scene.enter(h, good)
		good.arrange(scene)

		local session = again(scene)

		expect(ServerHarness.act(h, session, "SecondChanceRequest", {})).toEqual({
			ok = false,
			code = "no_window",
		})
		expect(h.ctx.Trip.cargoOf(session)).toEqual({})
	end)
end)

describe("What a player got just before leaving", function()
	-- The answer to asking again after coming back.
	local AFTER: { [string]: string } = {
		ClaimGoal = "wrong_goal",
		ClaimCollectionReward = "already_claimed",
		ClaimSpeciesReward = "already_claimed",
		Rebirth = "needs_speed",
		BuyBiome = "already_open",
	}
	for name, code in AFTER do
		it(`is not given again on the next visit: {name}`, function()
			local good = GoodRequests.byAction[name]
			local scene = Scene.enter(h, good)
			local args = good.arrange(scene)
			Scene.must(scene, name, args)

			local session = again(scene)

			expect(ServerHarness.act(h, session, name, args)).toEqual({ ok = false, code = code })
		end)
	end

	it("does not change once another server took the profile", function()
		for _, name in { "SellBeast", "ClaimGoal", "Rebirth" } do
			local good = GoodRequests.byAction[name]
			jest.resetModules()
			ServerHarness.destroy(h)
			h = ServerHarness.boot()
			local scene = Scene.enter(h, good)
			local args = good.arrange(scene)
			local key = PenSteps.keyOf(Scene.ATTACKER)
			h.store:stealSession(key)
			local saved = h.store:saved(key)

			local answer = h.ctx.NetRouter.dispatch(scene.session, name, args, "late")

			expect({ name, answer }).toEqual({ name, { ok = false, code = "not_ready" } })
			expect(h.store:saved(key)).toEqual(saved)
		end
	end)
end)

describe("A player who goes in and out", function()
	it("makes no more coins than one who stays", function()
		local scene = Scene.enter(h, {
			saved = {
				beasts = PenSteps.beasts(10, "meadow_rare"),
				settledAt = h.wallNow(),
			},
			arrange = Scene.none,
		})
		local session, player = scene.session, scene.player
		local rate = h.ctx.Pen.rateOf(session)
		local started = h.clock:now()
		for _ = 1, 20 do
			ServerHarness.run(h, 1)
			h.players:leave(player)
			h.clock:advance(1)
			player, session = ServerHarness.enter(h, Scene.ATTACKER, Vector3.new(0, 3, -200))
		end
		ServerHarness.run(h, 1)
		h.players:leave(player)
		player, session = ServerHarness.enter(h, Scene.ATTACKER, Vector3.new(0, 3, -200))

		local seconds = h.clock:now() - started
		local made = profileOf(session).uncollected + profileOf(session).coins
		expect(rate > 0).toBe(true)
		expect(made <= rate * seconds + 0.001).toBe(true)
	end)
end)
