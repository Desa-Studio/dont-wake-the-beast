--!strict
-- GoldenHourSteps: what the client specs of the Golden Hour share: a server with it switched on, and the clock at any
-- moment of it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GoldenHourRules = require(ReplicatedStorage.Shared.Rules.GoldenHourRules)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)

type Harness = ClientHarness.Harness

local GoldenHourSteps = {}

-- Has it on, or off.
function GoldenHourSteps.switch(harness: Harness, isOn: boolean)
	if isOn then
		Steps.push(harness, { goldenHour = true })
	else
		local listener =
			assert(harness.stateListener, "GoldenHourSteps: ClientState is not listening")
		listener({ values = {}, cleared = { "goldenHour" } })
	end
	ClientHarness.check(harness)
end

-- Lets the clock get to `seconds` after the next one begins, or before it.
function GoldenHourSteps.goTo(harness: Harness, seconds: number)
	local startsAt = GoldenHourRules.spanOf(harness.clock:now())
	ClientHarness.advance(harness, startsAt + seconds - harness.clock:now())
	-- What listens to a frame may hear of it before the clock of the night does.
	ClientHarness.check(harness)
end

-- Lets `seconds` go by in frames of a tenth.
function GoldenHourSteps.run(harness: Harness, seconds: number)
	for _ = 1, math.ceil(seconds * 10) do
		harness.clock:advance(0.1)
		harness.frame:Fire(0.1)
	end
end

return GoldenHourSteps
