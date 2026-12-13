--!strict
-- Tests for the edges of the rebirth (sprint 4 leftover of R001-T050): a server without Rebirth
-- still ends a trip as before, a rebirth publishes its reset only to its own ready session, and a
-- Calm a helper has in progress on someone else's cargo when they rebirth ends without spending.
-- The first two pin behaviour the sprint 4 code already had and its review asked to see tested.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local RebirthRules = require(ReplicatedStorage.Shared.Rules.RebirthRules)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local HarnessModules = require(ReplicatedStorage.Tests.server.HarnessModules)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)
local RebirthSteps = require(ReplicatedStorage.Tests.server.Services.RebirthSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local A, B, C = 8000000001, 8000000002, 8000000003
local SPECIES = "meadow_common"
local DRAIN = BeastRegistry.get(SPECIES).sleepDrain
-- Where PenSteps.carry captures: far from every plot, in Meadow.
local MEADOW = Vector3.new(0, 3, -200)
-- Within CalmDistance (8 studs) of a player who carries in MEADOW.
local BESIDE = MEADOW + Vector3.new(4, 0, 0)
-- Long enough for a fresh bar to fall below 100, short of any escape.
local FALL_SECONDS = 2

local h: ServerHarness.Harness?

local function harness(): ServerHarness.Harness
	return assert(h, "expected a booted harness")
end

local function calm(session: Session, target: number?): Context.ActionResult
	return ServerHarness.act(harness(), session, "CalmStart", { targetUserId = target })
end

-- Main's boot order without Rebirth, as a spec that lists its own modules boots it.
local function withoutRebirth(): { string | Lifecycle.Module }
	local modules: { string | Lifecycle.Module } = {}
	for _, name in HarnessModules.BOOT_ORDER do
		if name ~= "Rebirth" then
			table.insert(modules, name)
		end
	end
	return modules
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	h = nil
end)

afterEach(function()
	if h then
		ServerHarness.destroy(h)
	end
end)

describe("Rebirth edges", function()
	it("a trip ends as it did without ctx.Rebirth", function()
		local hh = ServerHarness.boot({ modules = withoutRebirth() })
		h = hh
		local ended: { string } = {}
		hh.ctx.Trip.TripEnded:Connect(function(_session: Session, reason: string)
			table.insert(ended, reason)
		end)
		local player, session = ServerHarness.enter(hh, A, MEADOW)
		PenSteps.carry(hh, player, session)
		ServerHarness.run(hh, FALL_SECONDS)
		expect(calm(session).ok).toBe(true)
		ServerHarness.run(hh, 2.2)
		expect(hh.ctx.Trip.calmChargesOf(session)).toBe(1)

		PenSteps.home(hh, player, session)

		expect(ended).toEqual({ "delivered" })
		expect(#assert(session.profile, "expected a profile").beasts).toBe(1)
		expect(hh.ctx.Trip.calmChargesOf(session)).toBe(UpgradeRules.calmCharges(0))
	end)
end)

describe("Rebirth edges of the state", function()
	it("publishes the reset to every ready session of the player only", function()
		local hh = ServerHarness.boot()
		h = hh
		local rebornPlayer, reborn = RebirthSteps.enter(hh, A, RebirthSteps.e14(hh))
		local otherPlayer = ServerHarness.enter(hh, B, MEADOW)
		-- A player whose profile is still loading: nothing of anyone's rebirth reaches them.
		local loading = hh.players:join(C)
		ServerHarness.step(hh, 0.1)
		local otherRebirths = ServerHarness.stateCount(hh, otherPlayer, "rebirths")

		expect(RebirthSteps.act(hh, reborn, "Rebirth").ok).toBe(true)

		expect(ServerHarness.lastState(hh, rebornPlayer, "rebirths")).toBe(1)
		expect(ServerHarness.lastState(hh, rebornPlayer, "carts")).toBe(RebirthRules.cartsFor(1))
		expect(ServerHarness.lastState(hh, rebornPlayer, "speed")).toBe(0)
		expect(ServerHarness.stateCount(hh, otherPlayer, "rebirths")).toBe(otherRebirths)
		expect(ServerHarness.lastState(hh, otherPlayer, "rebirths")).toBe(0)
		expect(ServerHarness.stateCount(hh, loading, "rebirths")).toBe(0)
	end)
end)

describe("Rebirth edges of the Calm", function()
	it("a helper's Calm in progress at a rebirth ends without spending", function()
		local hh = ServerHarness.boot()
		h = hh
		local targetPlayer, target = ServerHarness.enter(hh, A, MEADOW)
		PenSteps.carry(hh, targetPlayer, target)
		local helperPlayer, helper = RebirthSteps.enter(hh, B, RebirthSteps.e14(hh))
		ServerHarness.moveTo(hh, helperPlayer, BESIDE)
		ServerHarness.run(hh, FALL_SECONDS)
		expect(calm(helper, A).ok).toBe(true)
		ServerHarness.run(hh, 1)

		expect(RebirthSteps.act(hh, helper, "Rebirth").ok).toBe(true)
		ServerHarness.run(hh, 3)

		expect(hh.ctx.Trip.calmChargesOf(helper)).toBe(UpgradeRules.calmCharges(0))
		expect(ServerHarness.lastState(hh, helperPlayer, "calm")).toBeNil()
		expect(hh.ctx.Trip.metersOf(target)[1].rate).toBe(DRAIN)
	end)
end)
