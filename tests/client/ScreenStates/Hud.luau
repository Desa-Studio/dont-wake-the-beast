--!strict
-- Hud: the states of the HUD that Layouts checks: what the player sees at each moment of a trip. Those of
-- one step with several faces are in HudMoments.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local tripsDone = require(ReplicatedStorage.Tests.fixtures.TripsDone)
local Steps = require(script.Parent.Steps)
local Theme = require(StarterPlayer.StarterPlayerScripts.Client.UI.Theme)

type Harness = ClientHarness.Harness

local FROST = WorldLayout.gate("Frost")
-- Who was gone for two hours.
local BACK: { [string]: unknown } = {
	plot = 1,
	goals = 8,
	rebirths = 1,
	coins = 1850,
	speed = 420,
	pen = Steps.pen(7),
	absence = table.freeze({ coins = 393100, seconds = 7200, isMost = true }),
	uncollected = table.freeze({ value = 393100, at = 1000, rate = 0 }),
}
table.freeze(BACK)
-- The longest notice of who woke up: no name nor rate is longer.
local BIG_ONE = "Obsidian Dreamer is BIG! 7,200/s → 10.8K/s"
-- What the player did besides the list: a first nap, which is asked for before the rest of it.
local NAPPED = tripsDone({ "nap" })

local HUD: { Steps.State } = {
	{
		name = "Hud.Fresh",
		shows = {
			"MoreButton",
			"CoinsCounter",
			"SpeedCounter",
			"TutorialHint",
		},
		-- At home nothing of a trip, and in the tutorial nothing it does not need.
		hides = {
			"OpenShop",
			"IndexButton",
			"CalmButton",
			"SprintButton",
			"CartButton",
			"TreadmillPrompt",
		},
		seed = function(harness: Harness)
			harness.ownPosition = Steps.home
			local tutorial = { step = 1, goal = "capture" }
			Steps.push(harness, { plot = 1, calmCharges = 2, coins = 0, tutorial = tutorial })
		end,
	},
	{
		name = "Hud.Carrying",
		shows = { "SleepBar", "CageRow", "CartButton" },
		-- What guides the player at home would be in the way.
		hides = {
			"GoalLine",
			"RebirthMeter",
			"OpenShop",
			"MoreButton",
			"CoinsCounter",
			"SpeedCounter",
		},
		seed = function(harness: Harness)
			harness.ownPosition = Steps.home
			Steps.push(harness, Steps.trip(6, { coins = 3200000, speed = 608256000000, goals = 3 }))
		end,
	},
	{
		name = "Hud.Goal",
		shows = { "GoalLine", "GoalBar", "RebirthMeter", "OpenShop", "CoinsCounter" },
		hides = { "TutorialHint", "CartButton" },
		seed = function(harness: Harness)
			harness.ownPosition = Steps.home
			Steps.push(harness, {
				plot = 1,
				goals = 5,
				pen = Steps.pen(6),
				coins = 5200,
				speed = 640,
				goalTally = NAPPED,
			})
		end,
	},
	{
		-- Who comes back: the coins that wait on the pen, once the notice of them left.
		name = "Hud.GoalPrize",
		shows = { "GoalLine", Steps.text("Collect 393.1K!"), "RebirthMeter" },
		hides = { "GoalBar", "Toast" },
		seed = function(harness: Harness)
			harness.ownPosition = Steps.home
			-- One too short to be told: they are welcomed once, and here a notice stays.
			Steps.push(harness, { absence = { coins = 1, seconds = 1, isMost = false } })
			task.wait()
			Steps.push(harness, BACK)
		end,
	},
	{
		-- The first thing they read: who woke up, with the longest name there is.
		name = "Hud.BackWithABigOne",
		shows = { "Toast", Steps.text(BIG_ONE) },
		hides = { "GoalLine" },
		seed = function(harness: Harness)
			local back = table.clone(BACK)
			back.woke = { species = "volcano_epic", size = "Large", number = 1 }
			harness.ownPosition = Steps.home
			Steps.push(harness, back)
			task.wait()
			task.wait()
		end,
	},
	{
		name = "Hud.GoalNap",
		shows = { "GoalLine", Steps.text("Tuck a beast in bed!") },
		hides = { "GoalBar" },
		seed = function(harness: Harness)
			harness.ownPosition = Steps.home
			Steps.push(harness, { plot = 1, goals = 1, pen = Steps.pen(4), coins = 5200 })
		end,
	},
	{
		-- All that may be there at once at home: the parked cart too, and the longest goal.
		name = "Hud.GoalAtTheCart",
		shows = { "GoalLine", "RebirthMeter", "CartButton" },
		seed = function(harness: Harness)
			harness.ownPosition = Steps.cart
			Steps.push(harness, Steps.trip(0, { goals = 9, rebirths = 1, coins = 99999 }))
		end,
	},
	{
		name = "Hud.GoalClaim",
		shows = {
			"GoalLine",
			"RebirthMeter",
			Steps.text("Reach 300 Speed"),
			Steps.text("Claim 43.2K!"),
		},
		seed = function(harness: Harness)
			harness.ownPosition = Steps.home
			local uncollected = { value = 0, at = 1000, rate = 3600 }
			Steps.push(harness, { goalTally = NAPPED, uncollected = uncollected })
			Steps.push(harness, { plot = 1, goals = 1, speed = 900 })
		end,
	},
	{
		name = "Hud.CanRebirth",
		shows = { Steps.text("Ready to rebirth!"), Steps.text("Ready!") },
		hides = { "GoalBar" },
		seed = function(harness: Harness)
			harness.ownPosition = Steps.home
			Steps.push(harness, { plot = 1, goals = 6, speed = 2100, coins = 21000 })
		end,
	},
	{
		name = "Hud.AtTheBarrier",
		shows = { "SleepBar", "CageRow", "BarrierHint" },
		seed = function(harness: Harness)
			harness.ownPosition = Steps.barrier
			Steps.push(harness, Steps.trip(6))
		end,
	},
	{
		-- The longest count on its tile.
		name = "Hud.AtTheBarrierOfFrost",
		shows = { "BarrierHint" },
		seed = function(harness: Harness)
			harness.ownPosition = Vector3.new(0, 3, FROST.center.z + FROST.size.z / 2 + 10)
			local biomes = { "Meadow", "Swamp", "Canyon" }
			Steps.push(harness, Steps.trip(0, { coins = 4240000, biomes = biomes }))
		end,
	},
	{
		name = "Hud.AtTheTreadmill",
		shows = { "TreadmillPrompt" },
		hides = { "CartButton", "CalmButton", "SprintButton" },
		seed = function(harness: Harness)
			harness.ownPosition = Steps.treadmill
			Steps.push(harness, Steps.trip(0))
		end,
	},
	{
		-- The row of the cart takes the top of a phone: what the game says stays off the button all the same.
		name = "Hud.CartOutAtTheTreadmill",
		shows = { "TreadmillPrompt", "GoalLine", "CageRow" },
		apart = { "TreadmillPrompt", "GoalLine", "CageRow" },
		seed = function(harness: Harness)
			harness.ownPosition = Steps.treadmill
			local cage = { value = 100, at = 1000, rate = 0 }
			local cart = { index = 5, slots = 6, mode = "out", cage = cage, cageMax = 300 }
			Steps.push(harness, Steps.trip(0, { goals = 9, rebirths = 1, cart = cart }))
		end,
	},
	{
		name = "Hud.CartBrokenAtTheTreadmill",
		shows = { "TreadmillPrompt", "Toast", "Broken" },
		apart = { "TreadmillPrompt", "Toast" },
		seed = function(harness: Harness)
			harness.ownPosition = Steps.treadmill
			local cage = { value = 0, at = 1000, rate = 0 }
			local cart = { index = 5, slots = 6, mode = "broken", cage = cage, cageMax = 300 }
			Steps.push(harness, Steps.trip(0, { cart = cart, coins = 3200000 }))
		end,
	},
	{
		-- All there may be while the player trains: what they train for, the goal that is done there and, but
		-- on a phone, the rebirth (Clean).
		name = "Hud.Training",
		shows = {
			"TreadmillPrompt",
			"TrainingGoal",
			"GoalLine",
			Steps.text("Snorehorn"),
			Steps.text("Easy"),
		},
		hides = { "GetItButton" },
		seed = function(harness: Harness)
			harness.ownPosition = Steps.treadmill
			local training = { speed = 90, at = 1000, rate = 5, boostedUntil = 0 }
			local values = { plot = 1, goals = 1, speed = 90, training = training, coins = 5200 }
			-- The first nap would take the place of the goal, and it is not for the treadmill.
			Steps.push(harness, { biomes = { "Meadow" }, pen = Steps.pen(4), goalTally = NAPPED })
			Steps.push(harness, values)
		end,
	},
	{
		name = "Hud.TrainingDone",
		shows = { "TreadmillPrompt", "GetItButton", Steps.text("Go get it!") },
		seed = function(harness: Harness)
			harness.ownPosition = Steps.treadmill
			-- After its last goal: that of a rebirth would call too.
			Steps.push(harness, { plot = 1, goals = 13, rebirths = 2, biomes = { "Meadow" } })
			for _, speed in { 90, 1200 } do
				local training = { speed = speed, at = 1000, rate = 5, boostedUntil = 0 }
				Steps.push(harness, { speed = speed, training = training })
			end
		end,
	},
	{
		name = "Hud.Capturing",
		shows = { "CaptureButton", "SleepBar" },
		seed = function(harness: Harness)
			harness.ownPosition = Steps.wild
			local running = { calm = { endsAt = 1002 }, drinkUntil = 1200 }
			Steps.push(harness, Steps.trip(5, running))
			ClientHarness.beast(harness, "Sleeping", Vector3.new(3, 0, 0))
			ClientHarness.check(harness)
			-- Reason: the context types this signal as one that is only listened to.
			local carry =
				require(StarterPlayer.StarterPlayerScripts.Client.Controllers.Carry) :: any
			carry.CaptureProgress:Fire(0.5)
		end,
	},
	{
		name = "Hud.AtTheCart",
		shows = { "CartButton" },
		hides = { "CalmButton", "SprintButton" },
		seed = function(harness: Harness)
			harness.ownPosition = Steps.cart
			Steps.push(harness, Steps.trip(0))
		end,
	},
	{
		name = "Hud.CartBroken",
		shows = { "Broken", "RepairButton", "Toast" },
		seed = function(harness: Harness)
			harness.ownPosition = Steps.cart
			local cage = { value = 0, at = 1000, rate = 0 }
			local cart = { index = 5, slots = 6, mode = "broken", cage = cage, cageMax = 300 }
			Steps.push(harness, Steps.trip(0, { cart = cart, coins = 3200000 }))
		end,
	},
	{
		name = "Hud.SecondChance",
		shows = { "SecondChanceButton", "SleepBar" },
		seed = function(harness: Harness)
			harness.ownPosition = Steps.wild
			local now = harness.clock:now()
			local escape = { openedAt = now, endsAt = now + 10, requested = false }
			Steps.push(harness, Steps.trip(1, { escape = escape }))
		end,
	},
	{
		name = "Hud.Legendary",
		shows = { "Announcement", "SleepBar" },
		seed = function(harness: Harness)
			harness.ownPosition = Steps.wild
			local legendary = { species = "meadow_legendary", biome = "Meadow" }
			-- Only one that appears while the player is in the game is news.
			Steps.push(harness, { pen = {} })
			ClientHarness.check(harness)
			Steps.push(harness, Steps.trip(1, { legendary = legendary }))
		end,
	},
	{
		-- The longest news of the night, right after it.
		name = "Hud.GoldenDawn",
		shows = { "Announcement", Steps.text("Good morning! Golden beasts are out!") },
		seed = function(harness: Harness)
			harness.ownPosition = Steps.wild
			local index = 4
			while NightRules.kindOf(index) ~= "Golden" do
				index += 1
			end
			local _, endsAt = NightRules.spanOf(index)
			Steps.push(harness, { pen = {}, nightShift = endsAt - 0.5 - harness.clock:now() })
			ClientHarness.check(harness)
			ClientHarness.advance(harness, 1)
		end,
	},
	{
		name = "Hud.ChatOpen",
		-- With a keyboard the chat covers nothing and nothing slides away.
		on = { "Small", "Notch", "Tablet" },
		shows = { "CalmButton", "SprintButton" },
		hides = { "MoreButton", "OpenShop", "IndexButton", "CartButton" },
		seed = function(harness: Harness)
			harness.ownPosition = Steps.home
			Steps.push(harness, Steps.trip(1))
			-- Until then it is Roblox who opens the chat of a tablet, and the game closes it.
			ClientHarness.advance(harness, Theme.Chat.OpensWithin)
			harness.chatOpen = true
		end,
	},
	{
		name = "Hud.WelcomeBack",
		shows = { "Toast", "OpenShop" },
		seed = function(harness: Harness)
			harness.ownPosition = Steps.home
			Steps.push(harness, {
				plot = 1,
				coins = 3200000,
				absence = { coins = 1240000, seconds = 10800, isMost = true },
			})
		end,
	},
	{
		-- The steps are done and there are goals, but the golden beast goes first.
		name = "Hud.TutorialGolden",
		shows = { "TutorialHint" },
		hides = { "GoalLine", "IndexButton" },
		seed = function(harness: Harness)
			harness.ownPosition = Steps.home
			Steps.push(harness, {
				plot = 1,
				goals = 0,
				coins = 20,
				tutorial = { step = 6, goal = "golden", at = { x = 0, z = -300 } },
			})
		end,
	},
}
table.freeze(HUD)

return HUD
