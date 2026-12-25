--!strict
-- HudHelp: the states of the HUD of who may calm the beast of another player for no charge (spec 010, Q), and of
-- who has none left for their own, about to wake up (spec 012, AO).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(script.Parent.Steps)

type Harness = ClientHarness.Harness

-- A player with no charge beside one who carries a beast, `wait` seconds before their next free help.
local function helping(wait: number): (harness: Harness) -> ()
	return function(harness: Harness)
		local other = 8000000002
		harness.ownPosition = Steps.wild
		local model = ClientHarness.beast(harness, "Carried", Steps.wild - harness.here)
		model:SetAttribute("Carrier", other)
		ClientHarness.character(harness, other, Steps.wild + Vector3.new(4, 0, 0))
		local freeHelp = if wait > 0 then harness.clock:now() + wait else nil
		Steps.push(harness, { plot = 1, coins = 5200, calmCharges = 0, freeHelp = freeHelp })
		ClientHarness.check(harness)
	end
end

-- A player with no charge whose two beasts wake up, right after a toast came.
local function outOfCalm(harness: Harness)
	harness.ownPosition = Steps.wild
	local Toast = require(StarterPlayer.StarterPlayerScripts.Client.UI.Primitives.Toast)
	Toast.show("Your cart broke!", "bad")
	local values = Steps.trip(2, { calmCharges = 0 })
	for _, bar in values.trip :: { { value: number } } do
		bar.value = 0
	end
	Steps.push(harness, values)
end

local HELP: { Steps.State } = {
	{
		name = "Hud.OutOfCalm",
		shows = { "SleepBar", "CalmButton", Steps.text("Out of Calm! Run home!") },
		hides = { "Toast" },
		seed = outOfCalm,
	},
	{
		-- Beside who carries a beast, with the free help of the minute.
		name = "Hud.HelpFree",
		shows = { "CalmButton", "SprintButton", "CoinsCounter" },
		seed = helping(0),
	},
	{
		-- And with none left until the next one.
		name = "Hud.HelpIn",
		shows = { "CalmButton", "SprintButton", "CoinsCounter" },
		seed = helping(34),
	},
	{
		-- What both say on the tile of a phone.
		name = "Hud.HelpFreePhone",
		on = { "Small", "Notch" },
		shows = { Steps.text("FREE!") },
		seed = helping(0),
	},
	{
		name = "Hud.HelpInPhone",
		on = { "Small", "Notch" },
		shows = { Steps.text("0:34") },
		seed = helping(34),
	},
}
table.freeze(HELP)

return HELP
