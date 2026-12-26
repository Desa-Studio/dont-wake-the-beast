--!strict
-- Together: the states of the HUD with everything that may be there at once (R008-T13): the clock in its last
-- minute, the giant, the offer to invite, a Second Chance, what the player trains for and the notices.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Invites = require(ReplicatedStorage.Shared.Config.Invites)
local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local tripsDone = require(ReplicatedStorage.Tests.fixtures.TripsDone)
local GiantSteps = require(ReplicatedStorage.Tests.client.GiantSteps)
local Steps = require(script.Parent.Steps)

type Harness = ClientHarness.Harness
type Values = { [string]: unknown }

-- How long before a Legendary the clock is: it says so under the time, with its medal.
local BEFORE_LEGENDARY = 40
local BUBBLES = Treadmill.Bubbles
-- A bubble that is whole, and how long before its end one still is on the last device.
local BUBBLE_IN, BUBBLE_OUT = 0.5, 1.6
-- A giant that everybody calms.
local GIANT = { goal = 95, bar = { value = 40, at = 1000, rate = 8 } }
-- And one that a player at home still gets to in time.
local CALLS = { goal = 95, bar = { value = 40, at = 1000, rate = 1 } }

-- Puts a player at `place` with `values`, a drink that lasts and the clock about to bring a Legendary.
local function start(harness: Harness, place: Vector3, values: Values)
	harness.ownPosition = place
	local now = harness.clock:now()
	local shift = NightRules.nextLegendaryAt(now) - BEFORE_LEGENDARY - now
	Steps.push(harness, { nightShift = shift, drinkUntil = now + 125 })
	Steps.push(harness, values)
end

-- What a player at home has late in the game.
local function home(more: Values): Values
	local values: Values = {
		plot = 1,
		goals = 3,
		rebirths = 1,
		coins = 3200000,
		speed = 90,
		friends = 0,
		biomes = { "Meadow" },
		pen = Steps.pen(4),
	}
	for key, value in more do
		values[key] = value
	end
	return values
end

local function training(speed: number): Values
	return { speed = speed, at = 1000, rate = 5, boostedUntil = 0 }
end

-- Bubble `number` of a training, `age` seconds after it came out, for a player whose Speed is that of the end.
local function bubble(number: number, age: number): (harness: Harness) -> ()
	return function(harness: Harness)
		local from = harness.clock:now() - number * BUBBLES.Every - age
		local values = { training = training(90), giant = GiantSteps.view(CALLS) }
		start(harness, Steps.treadmill, home(values))
		Steps.push(harness, { bubblesFrom = from })
		ClientHarness.advance(harness, 0)
	end
end

local function toast(text: string)
	require(StarterPlayer.StarterPlayerScripts.Client.UI.Primitives.Toast).show(text, "bad")
end

local TOGETHER: { Steps.State } = {
	{
		name = "Together.Invite",
		shows = {
			"InviteOfferButton",
			"NightClock",
			"CoinsCounter",
			"RebirthMeter",
			"EnergyDrinkButton",
			"CartButton",
		},
		seed = function(harness: Harness)
			start(harness, Steps.cart, home({ trip = {} }))
			Steps.push(harness, Steps.trip(0))
			-- Something good, and the wait after it.
			Steps.push(harness, { rebirths = 2 })
			for _ = 1, 2 * (Invites.WaitSeconds + 1) do
				ClientHarness.advance(harness, 0.5)
			end
		end,
	},
	{
		-- A goal that calls, beside the parked cart.
		name = "Together.Claim",
		shows = { "GoalLine", "CartButton", "NightClock", "EnergyDrinkButton" },
		seed = function(harness: Harness)
			start(harness, Steps.cart, home({ goals = 1, rebirths = 0, goalTally = tripsDone() }))
			Steps.push(harness, Steps.trip(0))
			Steps.push(harness, { uncollected = { value = 0, at = 1000, rate = 3600 } })
		end,
	},
	{
		name = "Together.Notice",
		shows = { "Toast", "NightClock", "CoinsCounter", "RebirthMeter", "CartButton" },
		seed = function(harness: Harness)
			start(harness, Steps.cart, home({}))
			Steps.push(harness, Steps.trip(0))
			toast(Copy.Rewards.Host)
		end,
	},
	{
		name = "Together.Training",
		shows = { "TrainingGoal", "TreadmillPrompt", "GiantBar", "NightClock" },
		seed = function(harness: Harness)
			local values = { training = training(90), giant = GiantSteps.view(CALLS) }
			start(harness, Steps.treadmill, home(values))
		end,
	},
	{
		-- A bubble that just came out at the right, with all the rest.
		name = "Together.BubbleRight",
		shows = { "BubbleButton", "TrainingGoal", "TreadmillPrompt", "GiantBar" },
		seed = bubble(1, BUBBLE_IN),
	},
	{
		-- And one at the left, nearly as high as it goes.
		name = "Together.BubbleLeft",
		shows = { "BubbleButton", "TrainingGoal", "TreadmillPrompt", "GiantBar", "NightClock" },
		seed = bubble(2, BUBBLES.Seconds - BUBBLE_OUT),
	},
	{
		-- The golden one, which is larger, at the right and at the left, for who has to be told to tap it.
		name = "Together.GoldenRight",
		shows = { "BubbleButton", "TrainingGoal", "TreadmillPrompt", "GiantBar" },
		seed = bubble(BUBBLES.GoldenEvery, BUBBLE_IN),
	},
	{
		name = "Together.GoldenLeft",
		shows = { "BubbleButton", "TrainingGoal", "TreadmillPrompt", "GiantBar", "NightClock" },
		seed = function(harness: Harness)
			bubble(2 * BUBBLES.GoldenEvery, BUBBLES.Seconds - BUBBLE_OUT)(harness)
			Steps.push(harness, { bubbleTip = true })
			ClientHarness.advance(harness, 0)
		end,
	},
	{
		-- The card when it is the turn of the next rebirth.
		name = "Together.TrainingRebirth",
		shows = { "TrainingGoal", "TreadmillPrompt", "NightClock" },
		seed = function(harness: Harness)
			start(harness, Steps.treadmill, home({ training = training(90) }))
			local turns =
				require(StarterPlayer.StarterPlayerScripts.Client.UI.Theme).Hud.Training.Turns
			ClientHarness.advance(harness, turns.Beast + 0.5)
		end,
	},
	{
		name = "Together.TrainingNotice",
		shows = { "TrainingGoal", "TreadmillPrompt", "Toast", "NightClock" },
		seed = function(harness: Harness)
			start(harness, Steps.treadmill, home({ training = training(90) }))
			toast(Copy.Rewards.Host)
		end,
	},
	{
		name = "Together.TrainingDone",
		shows = { "GetItButton", "TreadmillPrompt", "GiantBar", "NightClock" },
		seed = function(harness: Harness)
			start(harness, Steps.treadmill, home({ training = training(90) }))
			Steps.push(harness, { speed = 1200, training = training(1200) })
			Steps.push(harness, { giant = GiantSteps.view(CALLS) })
		end,
	},
	{
		name = "Together.Giant",
		shows = { "GiantBar", "CalmButton", "NightClock" },
		seed = function(harness: Harness)
			start(harness, GiantSteps.light(), home({ giant = GiantSteps.view(GIANT) }))
		end,
	},
	{
		name = "Together.Carrying",
		shows = { "GiantLine", "SleepBar", "CageRow", "CalmButton", "SprintButton", "NightClock" },
		seed = function(harness: Harness)
			local giant = GiantSteps.view(GIANT)
			start(harness, GiantSteps.light(), Steps.trip(6, { giant = giant }))
		end,
	},
	{
		-- Beside a beast with the arms free, before the player holds the button.
		name = "Together.Capture",
		shows = { "CaptureButton", "NightClock", "CoinsCounter" },
		seed = function(harness: Harness)
			start(harness, Steps.wild, home({}))
			ClientHarness.beast(harness, "Sleeping", Vector3.new(3, 0, 0))
			ClientHarness.check(harness)
		end,
	},
	{
		name = "Together.Danger",
		shows = { "DangerOrder", "SleepBar", "CageRow", "CalmButton", "NightClock" },
		seed = function(harness: Harness)
			local values = Steps.trip(6, { giant = GiantSteps.view(GIANT) })
			for _, bar in values.trip :: { { value: number, rate: number } } do
				bar.value, bar.rate = 40, 8
			end
			start(harness, Steps.wild, values)
		end,
	},
	{
		name = "Together.Chance",
		shows = { "SecondChanceButton", "SleepBar", "CageRow", "CalmButton", "Toast", "NightClock" },
		seed = function(harness: Harness)
			local escape = { openedAt = 1000, endsAt = 1010, requested = false }
			local more = { giant = GiantSteps.view(GIANT), escape = escape }
			start(harness, GiantSteps.light(), Steps.trip(6, more))
			toast(Copy.Trip.Lost)
		end,
	},
	{
		name = "Together.TripEnds",
		shows = { "TripNews", "NightClock", "CalmButton" },
		seed = function(harness: Harness)
			start(harness, GiantSteps.light(), home({ giant = GiantSteps.view(GIANT) }))
			ClientHarness.notice(harness, { kind = "lost", cause = "rams", count = 12, speed = 90 })
		end,
	},
	{
		-- With a name as long as they get.
		name = "Together.Helped",
		shows = { "TripNews", "SleepBar", "CageRow", "CalmButton", "NightClock" },
		seed = function(harness: Harness)
			local helper = { name = "Wonderful_Mango_Man1", endsAt = 1002 }
			local more = { giant = GiantSteps.view(GIANT), helper = helper }
			start(harness, Steps.wild, Steps.trip(6, more))
		end,
	},
	{
		-- Two players with names as long as they get, for who is on their way with a load.
		name = "Together.Rescue",
		shows = {
			"SleepBar",
			"CageRow",
			"CalmButton",
			"NightClock",
			Steps.text("Wonderful_M… saved Marvelous_B…'s Eruption King!"),
		},
		apart = { "NightClock", "SleepBar", "WonderNotice/Line" },
		seed = function(harness: Harness)
			start(harness, Steps.wild, Steps.trip(6))
			ClientHarness.notice(harness, {
				kind = "rescue",
				helper = "Wonderful_Mango_Man1",
				carrier = "Marvelous_Banana_Boy",
				species = "volcano_legendary",
			})
			ClientHarness.check(harness)
		end,
	},
}
table.freeze(TOGETHER)

return TOGETHER
