--!strict
-- Tests for Tutorial with the real Trip: the first Common of a new player never wakes up (E01,
-- decision D90), and the ones after it do. Tutorial.spec covers the steps.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local TutorialSteps = require(ReplicatedStorage.Tests.server.CrossCutting.TutorialSteps)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local EscapeSteps = require(ReplicatedStorage.Tests.server.Services.Trip.EscapeSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local USER_ID = 7201

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Tutorial with the trips of the game", function()
	it("never lets the first Common wake up", function()
		local player, session = TutorialSteps.enter(h, USER_ID, 0)
		TutorialSteps.settle(h)
		local first = TutorialSteps.capturePointed(h, player, session)

		ServerHarness.run(h, 100)
		expect(CartSteps.bar(h, session, 1)).toBe(TripConfig.ProtectedSleep)
		expect(EscapeSteps.stateOf(h, first.id)).toBe("Carried")
		TutorialSteps.deliver(h, session)
		expect(#h.ctx.Pen.entriesOf(session)).toBe(1)

		local second = EscapeSteps.wake(h, session, EscapeSteps.COMMON)
		expect(EscapeSteps.stateOf(h, second)).toBe("Loose")
	end)

	-- Decision D109, with a Second Chance for sale: protected, it opens no window.
	it("never lets the Snorehorn of the sixth step wake up", function()
		h.marketplace:sell("SecondChance")
		local player, session = TutorialSteps.enter(h, USER_ID, 5, { speed = 150 })
		TutorialSteps.settle(h)
		local rare = TutorialSteps.capturePointed(h, player, session)

		ServerHarness.run(h, 100)

		expect(rare.species).toBe(EscapeSteps.RARE)
		expect(CartSteps.bar(h, session, 1)).toBe(TripConfig.ProtectedSleep)
		expect(ServerHarness.stateCount(h, player, "escape")).toBe(0)
		TutorialSteps.deliver(h, session)
		expect(h.ctx.Tutorial.stepOf(session)).toBe(6)
	end)
end)
