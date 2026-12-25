--!strict
-- AnalyticsSink: where the events of the game go (decision D91): AnalyticsService in a published
-- server, the log in Studio, which sends nothing. No line and no call carries the name or the id of
-- a player beyond the Player that AnalyticsService asks for.
local AnalyticsService = game:GetService("AnalyticsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Analytics)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Analytics = require(ReplicatedStorage.Shared.Types.Analytics)

type Event = Analytics.Event

local SCOPE = "AnalyticsSink"
-- The keys AnalyticsService reads the fields of an event under; it ignores any other.
local FIELD_KEYS: { string } = {
	Enum.AnalyticsCustomFieldKeys.CustomField01.Name,
	Enum.AnalyticsCustomFieldKeys.CustomField02.Name,
	Enum.AnalyticsCustomFieldKeys.CustomField03.Name,
}
table.freeze(FIELD_KEYS)
local FLOWS: { [string]: Enum.AnalyticsEconomyFlowType } = {
	Source = Enum.AnalyticsEconomyFlowType.Source,
	Sink = Enum.AnalyticsEconomyFlowType.Sink,
}
table.freeze(FLOWS)

local AnalyticsSink = {}

-- The fields under the keys of AnalyticsService.
-- Reason: that is the type the engine declares for the dictionary; every value here is text.
local function keyed(fields: { string }): { [string]: any }
	local byKey: { [string]: any } = {}
	for index, value in fields do
		byKey[FIELD_KEYS[index]] = value
	end
	return byKey
end

-- Makes the call of `service` that carries `event`.
local function call(service: AnalyticsService, player: Player, event: Event)
	if event.kind == "step" then
		service:LogOnboardingFunnelStepEvent(player, event.step, event.name)
	elseif event.kind == "funnel" then
		-- The empty text is the session of the funnel: there is only one for each player.
		service:LogFunnelStepEvent(player, event.funnel, "", event.step, event.name)
	elseif event.kind == "economy" then
		service:LogEconomyEvent(
			player,
			FLOWS[event.flow],
			Config.Currency,
			event.amount,
			event.balance,
			event.transaction,
			event.sku
		)
	else
		service:LogCustomEvent(player, event.name, event.value, keyed(event.fields))
	end
end

-- What the log says of `event`.
local function describe(event: Event): string
	if event.kind == "step" then
		return `step {event.step} {event.name}`
	elseif event.kind == "funnel" then
		return `funnel {event.funnel} {event.step} {event.name}`
	elseif event.kind == "economy" then
		local coins = `{event.flow} {event.amount} {Config.Currency}`
		return `economy {coins} for {event.sku} ({event.transaction}), balance {event.balance}`
	end
	return `custom {event.name} {event.value} [{table.concat(event.fields, ", ")}]`
end

-- Returns the sink that sends each event through `service`. A call that throws is counted, and the
-- first one warned about; it is never raised.
function AnalyticsSink.through(service: AnalyticsService): Analytics.Sink
	local warned = false
	return table.freeze({
		send = function(player: Player, event: Event)
			local ok, failure = pcall(call, service, player, event)
			if ok then
				return
			end
			Log.count(SCOPE, "send_failed")
			if not warned then
				warned = true
				Log.warn(SCOPE, `an event was not sent: {tostring(failure)}`)
			end
		end,
	})
end

-- Returns the sink of a published server.
function AnalyticsSink.live(): Analytics.Sink
	return AnalyticsSink.through(AnalyticsService)
end

-- Returns the sink of Studio: one line of the log per event.
function AnalyticsSink.studio(): Analytics.Sink
	return table.freeze({
		send = function(_player: Player, event: Event)
			Log.info("Analytics", describe(event))
		end,
	})
end

return AnalyticsSink
