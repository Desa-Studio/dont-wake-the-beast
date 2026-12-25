--!strict
-- Tests for AnalyticsSink: each event becomes the call of AnalyticsService that carries it, and a
-- call that throws is counted. Studio sends nothing, so this is the only place that sees the calls
-- before the game is published.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local AnalyticsSink = require(ReplicatedStorage.Shared.Infra.AnalyticsSink)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Analytics = require(ReplicatedStorage.Shared.Types.Analytics)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- Reason: a test cannot create a real Player; the sink hands it over without reading it.
local PLAYER = ({ Name = "Ann" } :: any) :: Player

local SALE: Analytics.Event = {
	kind = "economy",
	flow = "Source",
	amount = 40,
	balance = 90,
	transaction = "Gameplay",
	sku = "SellBeast",
}

-- A stand-in of AnalyticsService that keeps the arguments of every call under its name.
local function newService(): (AnalyticsService, { { unknown } })
	local calls: { { unknown } } = {}
	local fake = {}
	for _, name in
		{
			"LogOnboardingFunnelStepEvent",
			"LogFunnelStepEvent",
			"LogEconomyEvent",
			"LogCustomEvent",
		}
	do
		fake[name] = function(_self: unknown, ...: unknown)
			table.insert(calls, { name, ... })
		end
	end
	-- Reason: a test cannot create a service of the engine; the sink calls only these methods.
	return (fake :: any) :: AnalyticsService, calls
end

describe("AnalyticsSink.through", function()
	it("sends a step to the onboarding funnel", function()
		local service, calls = newService()
		AnalyticsSink.through(service).send(PLAYER, { kind = "step", step = 2, name = "Capture" })

		expect(calls).toEqual({ { "LogOnboardingFunnelStepEvent", PLAYER, 2, "Capture" } })
	end)

	it("sends a step of another funnel, which each player goes through once", function()
		local service, calls = newService()
		AnalyticsSink.through(service)
			.send(PLAYER, { kind = "funnel", funnel = "Goals", step = 3, name = "upgrades3" })

		expect(calls).toEqual({ { "LogFunnelStepEvent", PLAYER, "Goals", "", 3, "upgrades3" } })
	end)

	it("sends the coins with their flow, transaction and sku", function()
		local service, calls = newService()
		AnalyticsSink.through(service).send(PLAYER, SALE)

		local source = Enum.AnalyticsEconomyFlowType.Source
		expect(calls).toEqual({
			{ "LogEconomyEvent", PLAYER, source, "Coins", 40, 90, "Gameplay", "SellBeast" },
		})
	end)

	it("sends a custom event with its fields in order", function()
		local service, calls = newService()
		local fields = { "lost", "Swamp" }
		AnalyticsSink.through(service)
			.send(PLAYER, { kind = "custom", name = "TripEnd", value = 1, fields = fields })

		local named = { CustomField01 = "lost", CustomField02 = "Swamp" }
		expect(calls).toEqual({ { "LogCustomEvent", PLAYER, "TripEnd", 1, named } })
	end)

	it("counts a call that throws and raises nothing", function()
		-- Reason: a service without the methods throws on every call.
		local broken = ({} :: any) :: AnalyticsService
		local before = Log.counter("AnalyticsSink", "send_failed")
		local sink = AnalyticsSink.through(broken)
		sink.send(PLAYER, SALE)
		sink.send(PLAYER, SALE)

		expect(Log.counter("AnalyticsSink", "send_failed")).toBe(before + 2)
	end)
end)
