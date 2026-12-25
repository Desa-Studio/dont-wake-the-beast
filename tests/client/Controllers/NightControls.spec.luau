--!strict
-- Tests for NightControls: every client is in the same moment of the same night as the server, also after
-- a trial moved the clock (spec 007, J1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local GoldenHour = require(ReplicatedStorage.Shared.Config.GoldenHour)
local GoldenHourRules = require(ReplicatedStorage.Shared.Rules.GoldenHourRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local night: NightRules.Moment

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	night = NightRules.at(harness.clock:now())
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function goTo(at: number)
	ClientHarness.advance(harness, at - harness.clock:now())
end

describe("NightControls", function()
	it("is in the moment NightRules gives for the clock of the server", function()
		goTo(night.startsAt + 1.5)
		expect(ctx.NightControls.moment()).toEqual(NightRules.at(night.startsAt + 1.5))
	end)

	it("counts down to the night, to its dawn and to the next Legendary", function()
		goTo(night.startsAt - 84)
		expect(ctx.NightControls.toNight()).toBeCloseTo(84)
		goTo(night.startsAt + 5)
		expect(ctx.NightControls.toDawn()).toBeCloseTo(night.endsAt - night.startsAt - 5)
		local dawn = NightRules.nextLegendaryAt(harness.clock:now())
		expect(ctx.NightControls.toLegendary()).toBeCloseTo(dawn - harness.clock:now())
	end)

	it("tells each phase as it begins", function()
		local phases = {}
		ctx.NightControls.PhaseChanged:Connect(function(moment)
			table.insert(phases, moment.phase)
		end)
		harness.frame:Fire(0.1)
		expect(phases).toEqual({})
		for _, at in
			{
				night.startsAt - 15,
				night.startsAt,
				night.startsAt + 3,
				night.endsAt,
				night.endsAt + 3,
			}
		do
			goTo(at)
		end
		expect(phases).toEqual({ "Warning", "Falling", "Deep", "Dawn", "Day" })
	end)
end)

describe("NightControls and what the server says", function()
	it("goes along with a trial that moved the clock ahead", function()
		ShopSteps.pushRaw(harness, { nightShift = night.startsAt - harness.clock:now() + 1 })
		harness.frame:Fire(0.1)
		expect(ctx.NightControls.moment().phase).toBe("Falling")
	end)

	it("tells of the Golden Hour only while the server says there is one", function()
		local startsAt, endsAt = GoldenHourRules.spanOf(harness.clock:now())
		goTo(startsAt - 90)
		expect(ctx.NightControls.hourPhase()).toBeNil()
		ShopSteps.pushRaw(harness, { goldenHour = true })
		harness.frame:Fire(0.1)
		expect(ctx.NightControls.hourPhase()).toBe("Soon")
		expect(ctx.NightControls.toHour()).toBeCloseTo(90)
		goTo(endsAt - 40)
		expect(ctx.NightControls.hourPhase()).toBe("On")
		expect(ctx.NightControls.toHour()).toBeCloseTo(40)
		expect(ctx.NightControls.isGolden()).toBe(true)
		goTo(startsAt + 5 * GoldenHour.LastsSeconds)
		expect(ctx.NightControls.hourPhase()).toBeNil()
	end)

	it("ignores a shift that is not a number of seconds", function()
		ShopSteps.pushRaw(harness, { nightShift = "soon" })
		harness.frame:Fire(0.1)
		expect(ctx.NightControls.moment().phase).toBe("Day")
	end)
end)
