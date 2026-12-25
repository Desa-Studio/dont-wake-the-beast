--!strict
-- Tests for PeddlerControls: where the night peddler is, what he sells this player and the purchases (spec 009, K).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Peddler)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local PeddlerScene = require(ReplicatedStorage.Tests.client.PeddlerScene)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

describe("PeddlerControls", function()
	it("tells each phase as it begins", function()
		local phases = {}
		ctx.PeddlerControls.PhaseChanged:Connect(function(moment)
			table.insert(phases, moment.phase)
		end)
		local moment = PeddlerScene.moment(harness)
		for _, at in
			{
				moment.opensAt - Config.ComeSeconds,
				moment.opensAt,
				moment.closesAt,
				moment.closesAt + Config.LeaveSeconds,
			}
		do
			PeddlerScene.goTo(harness, at)
		end
		expect(phases).toEqual({ "Coming", "Open", "Leaving", "Away" })
	end)

	it("counts down to when he leaves and to when he is back", function()
		local moment = PeddlerScene.moment(harness)
		PeddlerScene.goTo(harness, moment.opensAt - 90)
		expect(ctx.PeddlerControls.toOpen()).toBeCloseTo(90)
		PeddlerScene.goTo(harness, moment.closesAt - 30)
		expect(ctx.PeddlerControls.toClose()).toBeCloseTo(30)
	end)

	it("goes along with a trial that moved the clock of the night", function()
		local moment = PeddlerScene.moment(harness)
		Steps.push(harness, { nightShift = moment.opensAt - harness.clock:now() })
		ClientHarness.advance(harness, 0)
		expect(ctx.PeddlerControls.moment().phase).toBe("Open")
	end)
end)

describe("PeddlerControls with Sam switched off", function()
	it("has him away, whatever the night, until he is back on", function()
		PeddlerScene.open(harness, 5000)
		expect(ctx.PeddlerControls.comes()).toBe(true)

		Steps.push(harness, { switchedOff = { Sam = true } })
		ClientHarness.advance(harness, 0)
		expect(ctx.PeddlerControls.comes()).toBe(false)
		expect(ctx.PeddlerControls.moment().phase).toBe("Away")
		expect(ctx.PeddlerControls.stock()).toBeNil()

		Steps.push(harness, { switchedOff = { Bed = true } })
		ClientHarness.advance(harness, 0)
		expect(ctx.PeddlerControls.moment().phase).toBe("Open")
	end)
end)

describe("What PeddlerControls says he sells", function()
	it("has a stock only while he sells, and never that of another visit", function()
		PeddlerScene.open(harness, 5000)
		expect(assert(ctx.PeddlerControls.stock(), "his stock").offers).toEqual(PeddlerScene.offers)

		local visit = PeddlerScene.moment(harness).visit
		Steps.push(harness, { peddler = { visit = visit - 3, offers = PeddlerScene.offers } })
		expect(ctx.PeddlerControls.stock()).toBeNil()

		PeddlerScene.stock(harness)
		PeddlerScene.goTo(harness, PeddlerScene.moment(harness).closesAt)
		expect(ctx.PeddlerControls.stock()).toBeNil()
	end)

	it("ignores a stock that is not one", function()
		PeddlerScene.open(harness, 5000)
		Steps.push(harness, { peddler = "all of it" })
		expect(ctx.PeddlerControls.stock()).toBeNil()
	end)
end)

describe("A purchase of PeddlerControls", function()
	it("asks once for what the player presses and tells that they have it", function()
		PeddlerScene.open(harness, 5000)
		harness.answers.BuyFromPeddler = function(): unknown
			task.wait()
			return { ok = true, value = true }
		end
		local got = {}
		ctx.PeddlerControls.Bought:Connect(function(shelf, offer)
			table.insert(got, { shelf = shelf, goods = offer.goods })
		end)

		ctx.PeddlerControls.buy(1)
		ctx.PeddlerControls.buy(1)
		expect(ctx.PeddlerControls.isWaiting(1)).toBe(true)
		Stage.waitFor(function(): boolean
			return not ctx.PeddlerControls.isWaiting(1)
		end)

		expect(ClientHarness.sentNames(harness)).toEqual({ "BuyFromPeddler" })
		expect(got).toEqual({ { shelf = 1, goods = "Drink" } })
		expect(ctx.PeddlerControls.isWaiting(1)).toBe(false)
	end)

	it("tells why the server refused", function()
		PeddlerScene.open(harness, 5000)
		harness.answers.BuyFromPeddler = function(): unknown
			return { ok = false, code = "pen_full" }
		end
		local codes = {}
		ctx.PeddlerControls.Refused:Connect(function(code)
			table.insert(codes, code)
		end)

		ctx.PeddlerControls.buy(2)
		task.wait()

		expect(codes).toEqual({ "pen_full" })
	end)
end)
