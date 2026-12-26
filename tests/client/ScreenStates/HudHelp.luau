--!strict
-- HudHelp: the states of the HUD of who may calm the beast of another player for no charge (spec 010, Q), and of
-- who has none left for their own, about to wake up (spec 012, AO).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local TreadmillRules = require(ReplicatedStorage.Shared.Rules.TreadmillRules)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)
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

-- A new player beside their first beast, and one with five in the cart who only tapped the sixth: the finger says
-- that the button is held (Hud/CaptureGesture).
local function learning(harness: Harness)
	harness.ownPosition = Steps.wild
	Steps.push(harness, { plot = 1, coins = 0, tutorial = { step = 1, goal = "capture" } })
	ClientHarness.beast(harness, "Sleeping", Vector3.new(3, 0, 0))
	ClientHarness.check(harness)
end

local function tapped(harness: Harness)
	harness.ownPosition = Steps.wild
	Steps.push(harness, Steps.trip(5))
	ClientHarness.beast(harness, "Sleeping", Vector3.new(3, 0, 0))
	ClientHarness.check(harness)
	-- Reason: the context types this signal as one that is only listened to.
	local carry = require(StarterPlayer.StarterPlayerScripts.Client.Controllers.Carry) :: any
	carry.CaptureRefused:Fire("too_soon", "beast-1")
end

-- Who opened the pen for a first nap and tucked nobody in: they are sent for another beast.
local function sentForAnother(harness: Harness)
	harness.ownPosition = Steps.home
	Steps.push(harness, {
		plot = 1,
		coins = 2500,
		goals = ShopSteps.before("speed800"),
		rebirths = 1,
		pen = Steps.pen(4),
		penCapacity = 10,
	})
	local panels = require(StarterPlayer.StarterPlayerScripts.Client.Controllers.PanelControls)
	panels.open("Pen")
	panels.close()
	for _ = 0, Goals.NapTrySeconds do
		ClientHarness.advance(harness, 1)
	end
end

-- On the treadmill with no coins for the dearest Energy Drink that is said with all its digits.
local function poor(harness: Harness)
	harness.ownPosition = Steps.treadmill
	local rebirths = 0
	while TreadmillRules.drinkPrice(rebirths + 1) < 1e6 and rebirths < 50 do
		rebirths += 1
	end
	local training = { speed = 5000, at = 1000, rate = 5, boostedUntil = 0 }
	Steps.push(harness, { plot = 1, coins = 1, rebirths = rebirths, training = training })
end

-- Who closed the window of their full pen, with the beast still in their arms.
local function closedFull(harness: Harness)
	harness.ownPosition = Steps.home
	local values = Steps.trip(1, { goals = 1, pen = Steps.pen(10), penCapacity = 10 })
	values.fullPen = { species = "meadow_epic" }
	Steps.push(harness, values)
	require(StarterPlayer.StarterPlayerScripts.Client.Controllers.PanelControls).close()
end

-- Who has the Speed of their goal and trains on, with a trip to do.
local function trainsOn(harness: Harness)
	harness.ownPosition = Steps.treadmill
	local training = { speed = 305, at = 1000, rate = 5, boostedUntil = 0 }
	local goals = ShopSteps.before("upgrades3")
	Steps.push(harness, { plot = 1, coins = 900, goals = goals, speed = 305, training = training })
end

local HELP: { Steps.State } = {
	{
		name = "Hud.FullPenClosed",
		shows = { "GoalLine", Steps.text("Your pen is full!"), "SleepBar" },
		apart = { "GoalLine", "SleepBar", "SprintButton", "CalmButton" },
		seed = closedFull,
	},
	{
		-- Who wants to train, with something to do elsewhere: on a phone the goal is folded.
		name = "Hud.TrainsAnyway",
		shows = { "TrainingGoal", "TreadmillPrompt", "MoreButton" },
		apart = { "GoalTile", "MoreButton", "TrainingGoal", "TrainBubble" },
		seed = function(harness: Harness)
			harness.ownPosition = Steps.treadmill
			local goals = ShopSteps.before("swampBeast")
			local values = { plot = 1, coins = 900, goals = goals, rebirths = 1, speed = 900 }
			Steps.push(harness, values)
			Steps.push(harness, { biomes = { "Meadow", "Swamp" } })
			local training = { speed = 900, at = 1000, rate = 5, boostedUntil = 0 }
			Steps.push(harness, { training = training })
			ClientHarness.advance(harness, 0.3)
		end,
	},
	{
		name = "Hud.TrainsOn",
		shows = { "GoalLine", "TreadmillPrompt", Steps.text("Bring home an Epic") },
		hides = { "TrainingGoal" },
		seed = trainsOn,
	},
	{
		name = "Hud.Another",
		shows = { "GoalLine", Steps.text("Go get one more beast!") },
		seed = sentForAnother,
	},
	{
		-- What is missing goes beside the counter, also in Spanish and Portuguese.
		name = "Hud.DrinkPoor",
		shows = { "Toast", "CoinsCounter", "EnergyDrinkButton" },
		apart = {
			"Toast",
			"CoinsCounter",
			"SpeedCounter",
			"RebirthMeter",
			"EnergyDrinkButton",
		},
		press = { "DrinkButton" },
		seed = poor,
	},
	{
		name = "Hud.HoldFinger",
		shows = { "CaptureButton", "HoldFinger", "TutorialHint" },
		apart = { "HoldFinger", "TutorialHint", "SprintButton" },
		seed = learning,
	},
	{
		name = "Hud.HoldLonger",
		shows = { "CaptureButton", "HoldFinger", "Toast", "SleepBar" },
		apart = { "HoldFinger", "Toast", "SprintButton", "CalmButton" },
		seed = tapped,
	},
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
