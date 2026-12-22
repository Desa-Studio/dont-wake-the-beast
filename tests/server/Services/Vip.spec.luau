--!strict
-- Tests for Vip and for what the VIP pass gives: the tag in the chat, 10% more Speed and 10%
-- more coins (decision D87).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ShopConfig = require(ReplicatedStorage.Shared.Config.Shop)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local HarnessModules = require(ReplicatedStorage.Tests.server.HarnessModules)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local A = 8000000001
local B = 8000000002
local HOUR = 3600

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- Puts the pass of `userId` on sale and gives it to them.
local function ownVip(userId: number)
	h.marketplace:sell("Vip")
	h.marketplace:own(userId, "Vip", true)
end

-- A player with one Common, 1 coin a second, who was away for `seconds`.
local function enter(userId: number, seconds: number): (Player, Session)
	local beasts = PenSteps.beasts(1, "meadow_common")
	return PenSteps.seeded(h, userId, { beasts = beasts, settledAt = h.wallNow() - seconds })
end

-- The coins on the pen of `session` now.
local function onPen(session: Session): number
	return EconomyRules.accrued(h.ctx.Pen.uncollectedOf(session), h.clock:now())
end

describe("The tag of the VIP pass", function()
	it("is sold as a pass that is not on sale yet", function()
		expect(ShopConfig.Passes.Vip.Id).toBe(0)
	end)

	it("tags the owner of the pass and nobody else", function()
		ownVip(A)

		local owner = enter(A, 0)
		local other = enter(B, 0)

		expect(h.chatTags[owner]).toBe("VIP")
		expect(h.chatTags[other]).toBeNil()
	end)

	it("tags a pass that is read after the profile loaded", function()
		ownVip(A)
		h.marketplace:holdOwns()
		local player = enter(A, 0)
		expect(h.chatTags[player]).toBeNil()

		h.marketplace:releaseOwns()

		expect(h.chatTags[player]).toBe("VIP")
	end)

	it("takes the tag away with the pass", function()
		ownVip(A)
		local player = enter(A, 0)
		expect(h.chatTags[player]).toBe("VIP")

		h.marketplace:own(A, "Vip", false)
		ServerHarness.step(h, ShopConfig.PassCheckSeconds)

		expect(h.chatTags[player]).toBeNil()
	end)
end)

describe("The bonuses of the VIP pass", function()
	it("gains 10% more Speed", function()
		ownVip(A)
		local player, session = PenSteps.seeded(h, A, {})
		local index = assert(h.ctx.World.plotOf(session), "expected a plot")
		local belt = WorldLayout.plot(index).treadmill
		ServerHarness.moveTo(h, player, Vector3.new(belt.x, 3, belt.z))

		expect(ServerHarness.act(h, session, "TreadmillMount", {}).ok).toBe(true)
		ServerHarness.step(h, 10)
		ServerHarness.act(h, session, "TreadmillDismount", {})

		expect(h.ctx.Treadmill.speedOf(session)).toBeCloseTo(55)
	end)

	it("makes 10% more coins, on top of 2x", function()
		ownVip(A)
		h.marketplace:sell("DoubleCoins")
		h.marketplace:own(A, "DoubleCoins", true)
		local _, session = enter(A, 0)

		ServerHarness.step(h, 10)

		expect(onPen(session)).toBeCloseTo(22)
	end)

	it("completes the absence when VIP is read after 2x Coins", function()
		ownVip(A)
		h.marketplace:sell("DoubleCoins")
		h.marketplace:own(A, "DoubleCoins", true)
		h.marketplace:holdOwns()
		h.marketplace:releaseOwns("DoubleCoins")
		local _, session = enter(A, HOUR)
		expect(onPen(session)).toBeCloseTo(2 * HOUR)

		h.marketplace:releaseOwns("Vip")

		expect(onPen(session)).toBeCloseTo(7920)
	end)
end)

describe("The shop without the Vip module", function()
	it("leaves the shop working without its module", function()
		ServerHarness.destroy(h)
		jest.resetModules()
		local modules: { string | Lifecycle.Module } = {}
		for _, name in HarnessModules.BOOT_ORDER do
			if name ~= "Vip" then
				table.insert(modules, name)
			end
		end
		h = ServerHarness.boot({ modules = modules })
		ownVip(A)

		local player, session = enter(A, 0)

		expect(h.ctx.Shop.coinsFactor(session)).toBeCloseTo(1.1)
		expect(h.chatTags[player]).toBeNil()
	end)
end)
