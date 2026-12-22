--!strict
-- Tests for Shop, the passes Roblox has not told about yet: the client hears which they are, so that
-- the shop does not offer them to someone who may own them (decision D87).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local A = 8000000001
local GATE = Vector3.new(0, 3, 0)

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
	local Log = require(ReplicatedStorage.Shared.Infra.Log)
	jest.spyOn(Log, "warn").mockImplementation(function() end)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- The shop the client of `player` was last told.
local function shopOf(player: Player): any
	ServerHarness.step(h, 0.2)
	return ServerHarness.lastState(h, player, "shop")
end

describe("The passes that were not read yet", function()
	it("are told to the client until each one is read", function()
		h.marketplace:sell("DoubleCoins", "AutoCollect")
		h.marketplace:own(A, "DoubleCoins", true)
		h.marketplace:holdOwns()
		local player = ServerHarness.enter(h, A, GATE)
		expect(shopOf(player).unread).toEqual({ "DoubleCoins", "AutoCollect" })

		-- Not owned: nothing changed for the player but that it is known.
		h.marketplace:releaseOwns("AutoCollect")
		expect(shopOf(player).unread).toEqual({ "DoubleCoins" })
		expect(shopOf(player).passes).toEqual({})

		h.marketplace:releaseOwns()
		expect(shopOf(player).unread).toBeNil()
		expect(shopOf(player).passes).toEqual({ "DoubleCoins" })
	end)

	it("stay so while Roblox does not answer, and only the first time", function()
		h.marketplace:sell("DoubleCoins")
		h.marketplace:failOwns(1)
		local player = ServerHarness.enter(h, A, GATE)
		expect(shopOf(player).unread).toEqual({ "DoubleCoins" })

		ServerHarness.step(h, 10)
		expect(shopOf(player).unread).toBeNil()

		h.marketplace:failOwns(1)
		ServerHarness.step(h, 60)
		expect(shopOf(player).unread).toBeNil()
	end)

	it("are none when no pass is for sale", function()
		local player = ServerHarness.enter(h, A, GATE)

		expect(shopOf(player).unread).toBeNil()
	end)
end)
