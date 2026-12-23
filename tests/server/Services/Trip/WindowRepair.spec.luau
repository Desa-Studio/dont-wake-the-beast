--!strict
-- Tests for Trip and Carts, a cart that comes back while the escape window of a beast in the arms is
-- open (decision D89): it is no way to save the beast without paying.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local ShopSteps = require(ReplicatedStorage.Tests.server.Services.Shop.ShopSteps)
local EscapeSteps = require(ReplicatedStorage.Tests.server.Services.Trip.EscapeSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local A = 8000000001
local KEY = "SecondChance"

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
	h.marketplace:sell(KEY)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- A player whose cart broke carries a Rare in their arms, it wakes up, they ask for a Second Chance
-- and walk home, where they pay for the cart. Returns the player, the session and the beast's id.
local function repairMeanwhile(): (Player, Session, string)
	local player, session = CartSteps.enter(h, A, { coins = 1e6 })
	CartSteps.breakCart(h, session)
	local beastId = EscapeSteps.open(h, player, session)
	expect(EscapeSteps.ask(h, session).ok).toBe(true)
	CartSteps.home(h, session)
	expect(ServerHarness.act(h, session, "CartRepair", {}).ok).toBe(true)
	EscapeSteps.settle(h)
	expect(CartSteps.view(h, session).mode).toBe("out")
	expect(EscapeSteps.stateOf(h, beastId)).toBe("Carried")
	return player, session, beastId
end

describe("A cart repaired while the window of the arms is open", function()
	it("does not keep the beast when the prompt is cancelled", function()
		local player, session, beastId = repairMeanwhile()

		h.marketplace:closePrompt(player, KEY, false)
		EscapeSteps.settle(h)

		expect(EscapeSteps.stateOf(h, beastId)).toBe("Loose")
		expect(h.ctx.Trip.countOf(session)).toBe(0)
		expect(CartSteps.view(h, session).mode).toBe("out")
		expect(CartSteps.cage(h, session)).toBe(CartSteps.view(h, session).cageMax)
	end)

	it("does not keep it when the time ends, nor lose its cage meanwhile", function()
		local _, session, beastId = repairMeanwhile()
		-- Out of the delivery zone, which would fill the cage again.
		CartSteps.toPlot(h, session)
		ServerHarness.run(h, 10)
		expect(CartSteps.cage(h, session)).toBe(CartSteps.view(h, session).cageMax)

		ServerHarness.run(h, 20)

		expect(EscapeSteps.stateOf(h, beastId) == "Carried").toBe(false)
		expect(h.ctx.Trip.countOf(session)).toBe(0)
		expect(h.ctx.Pen.entriesOf(session)).toEqual({})
	end)

	it("keeps its whole cage when the beast is paid for, and takes it home", function()
		local _, session, beastId = repairMeanwhile()

		ShopSteps.receipt(h, session, KEY, "r1")

		expect(CartSteps.cage(h, session)).toBe(CartSteps.view(h, session).cageMax)
		expect(CartSteps.bar(h, session, 1)).toBeCloseTo(TripConfig.SecondChanceSleep)
		EscapeSteps.settle(h)
		expect(EscapeSteps.stateOf(h, beastId)).toBe("Penned")
	end)
end)
