--!strict
-- Tests for Trip and the Second Chance every new player starts with (spec 012, AP): it saves by itself the
-- first valuable beast that wakes up, before anything is offered for Robux.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)
local ShopSteps = require(ReplicatedStorage.Tests.server.Services.Shop.ShopSteps)
local EscapeSteps = require(ReplicatedStorage.Tests.server.Services.Trip.EscapeSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local A = 8000000001
local KEY = "SecondChance"
-- Who never played has no `createdAt` yet.
local NEW: PenSteps.Saved = { createdAt = 0 }

-- Whatever the game gives now: with 0 nobody gets one, and this is still how it works.
jest.mock(ReplicatedStorage.Shared.Config.Trip, function()
	local config = table.clone(jest.requireActual(ReplicatedStorage.Shared.Config.Trip) :: any)
	config.FreeSecondChances = 1
	return config
end)

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
	h.marketplace:sell(KEY)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("The first Second Chance", function()
	it("saves the first Rare without a window, and the second one opens it (E18)", function()
		local player, session = PenSteps.seeded(h, A, NEW)

		local first = EscapeSteps.wake(h, session, EscapeSteps.RARE)
		expect(EscapeSteps.view(h, player)).toBeNil()
		expect(EscapeSteps.stateOf(h, first)).toBe("Carried")
		expect(ShopSteps.outcomes(h, player)).toEqual({ "SecondChance first" })
		expect(ShopSteps.holdings(h, session).secondChances).toBe(0)

		CartSteps.home(h, session)
		EscapeSteps.open(h, player, session)
	end)

	it("is not spent on a Common", function()
		local player, session = PenSteps.seeded(h, A, NEW)
		EscapeSteps.wake(h, session, EscapeSteps.COMMON)
		expect(ShopSteps.holdings(h, session).secondChances).toBe(1)
		expect(ShopSteps.outcomes(h, player)).toEqual({})
	end)

	it("is there with nothing for sale", function()
		h.marketplace:withdraw(KEY)
		local player, session = PenSteps.seeded(h, A, NEW)
		EscapeSteps.wake(h, session, EscapeSteps.RARE)
		expect(ShopSteps.outcomes(h, player)).toEqual({ "SecondChance first" })
	end)

	it("goes before the others the player has, which say what they always did", function()
		local player, session = PenSteps.seeded(h, A, NEW)
		h.ctx.Shop.addSecondChances(session, 1)
		EscapeSteps.wake(h, session, EscapeSteps.RARE)
		CartSteps.home(h, session)
		EscapeSteps.wake(h, session, EscapeSteps.RARE)
		expect(ShopSteps.outcomes(h, player)).toEqual({
			"SecondChance first",
			"SecondChance rescued",
		})
	end)

	it("is not for who played before", function()
		local player, session = PenSteps.seeded(h, A, {})
		expect(ShopSteps.holdings(h, session).secondChances).toBe(0)
		EscapeSteps.open(h, player, session)
		expect(ShopSteps.outcomes(h, player)).toEqual({})
	end)
end)
