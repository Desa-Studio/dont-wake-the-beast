--!strict
-- HudMoments: the states of the HUD where one piece has several faces: the Sleep bars by mood, the cart that
-- waits, the barrier by what the player has, the offer to save a beast, the treadmill of the tutorial
-- and the notices (R001-T116).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local NightConfig = require(ReplicatedStorage.Shared.Config.Night)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local WonderLooks = require(ReplicatedStorage.Shared.Config.WonderLooks)
local Wonders = require(ReplicatedStorage.Shared.Config.Wonders)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local GiantSteps = require(ReplicatedStorage.Tests.client.GiantSteps)
local Steps = require(script.Parent.Steps)

type Harness = ClientHarness.Harness
type Values = { [string]: unknown }

-- A seed that sends `values` to a player at `place`.
local function at(place: Vector3, values: Values): (harness: Harness) -> ()
	return function(harness: Harness)
		harness.ownPosition = place
		Steps.push(harness, values)
	end
end

-- `count` beasts whose bars hold `value`, and `more` on top.
local function moods(count: number, value: number, more: Values?): Values
	local values = Steps.trip(count, more)
	for _, bar in values.trip :: { { value: number } } do
		bar.value = value
	end
	return values
end

-- The cart of an owner who is home, on its way back.
local WAITING = {
	index = 5,
	slots = 6,
	mode = "broken",
	cage = { value = 0, at = 1000, rate = 0 },
	cageMax = 300,
	repairAt = 1015,
}

-- A cart that its beasts, awake, are about to break.
local BREAKING = {
	index = 5,
	slots = 6,
	mode = "out",
	cage = { value = 60, at = 1000, rate = 1 },
	cageMax = 300,
}

-- The window to save one of `count` beasts, as the server tells it.
local function escape(count: number, requested: boolean): Values
	return moods(count, 0, { escape = { openedAt = 1000, endsAt = 1005, requested = requested } })
end

-- The same with six, while a step of the tutorial and a Legendary that just appeared want its place.
local function chanceSix(harness: Harness)
	harness.ownPosition = Steps.wild
	-- Only one that appears while the player is in the game is news.
	Steps.push(harness, { pen = {}, tutorial = { step = 5, goal = "bring" } })
	ClientHarness.check(harness)
	Steps.push(harness, { legendary = { species = "meadow_legendary", biome = "Meadow" } })
	Steps.push(harness, escape(6, false))
	ClientHarness.check(harness)
end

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

-- The film of the second rebirth, which has the most cards, with all of them there.
local function reborn(harness: Harness)
	harness.ownPosition = Steps.home
	Steps.push(harness, { plot = 1, coins = 150000, rebirths = 1 })
	ClientHarness.advance(harness, 0)
	Steps.push(harness, { coins = 0, rebirths = 2 })
	for _ = 1, 4 do
		ClientHarness.advance(harness, 0.5)
	end
end

-- A star about to fall on Meadow, or that has made a beast of Frost a `kind`, for a player at home or on the
-- way with `trip`.
local function star(kind: string?, trip: Values?): (harness: Harness) -> ()
	return function(harness: Harness)
		harness.ownPosition = if trip then Steps.wild else Steps.home
		Steps.push(harness, trip or { plot = 1, coins = 5200 })
		ClientHarness.check(harness)
		Steps.push(harness, {
			star = {
				id = "beast-1",
				species = if kind then "frost_rare" else "meadow_common",
				biome = if kind then "Frost" else "Meadow",
				x = 0,
				z = -400,
				at = harness.clock:now() + (if kind then 0 else Wonders.Star.WarnSeconds),
				kind = kind,
			},
		})
		ClientHarness.advance(harness, 0.05)
	end
end

-- A Shadow with the longest name that has just come, for a player at home or on the way with `trip`.
local function shadow(trip: Values?): (harness: Harness) -> ()
	return function(harness: Harness)
		harness.ownPosition = if trip then Steps.wild else Steps.home
		Steps.push(harness, trip or { plot = 1, coins = 5200 })
		ClientHarness.check(harness)
		local wonder = { id = "beast-1", species = "frost_rare", kind = "Shadow", biome = "Frost" }
		local place = { x = 0, z = -2500, at = harness.clock:now(), fell = false }
		for name, value in place :: Values do
			(wonder :: any)[name] = value
		end
		Steps.push(harness, { wonders = { wonder } })
		-- Its title waits for the bolt, by the seconds of the frames.
		harness.frame:Fire(WonderLooks.Omen.StrikeAt)
		ClientHarness.advance(harness, 0.05)
	end
end

-- A player in Meadow with empty hands whose nearest beast is at `toward` from the camera, out of the screen.
local function lost(toward: Vector3): (harness: Harness) -> ()
	return function(harness: Harness)
		local spot = Vector3.new(0, 3, -WorldLayout.biome("Meadow").start - 120)
		harness.here, harness.ownPosition = spot, spot
		harness.toCamera = function(): Vector3?
			return toward
		end
		harness.toScreen = function(): Vector2?
			return nil
		end
		Steps.push(harness, { plot = 1, coins = 5200, calmCharges = 2 })
		ClientHarness.beast(harness, "Sleeping", Vector3.new(0, 0, 40))
		ClientHarness.check(harness)
		for _ = 1, 16 do
			harness.frame:Fire(0.25)
		end
	end
end

local MOMENTS: { Steps.State } = {
	{ name = "Hud.LostRight", shows = { "Pin" }, seed = lost(Vector3.new(60, -4, 2)) },
	{ name = "Hud.LostLeft", shows = { "Pin" }, seed = lost(Vector3.new(-60, -4, 2)) },
	{ name = "Hud.LostBehind", shows = { "Pin" }, seed = lost(Vector3.new(0, -10, 60)) },
	{ name = "Hud.LostAtStick", shows = { "Pin" }, seed = lost(Vector3.new(-60, -34, 60)) },
	{ name = "Hud.LostAtJump", shows = { "Pin" }, seed = lost(Vector3.new(60, -34, 60)) },
	{
		name = "Hud.Reborn",
		seed = reborn,
		on = { "Small", "Desktop" },
		shows = { "TrainingCard", "StayCard", "CartCard", Steps.text("REBIRTH 2!") },
		hides = { "CoinsCounter", "PenButton" },
	},
	{
		name = "Hud.Restless",
		shows = { "SleepBar", "CageRow" },
		seed = at(Steps.home, moods(6, 20)),
	},
	{
		name = "Hud.CageBreaking",
		shows = { "SleepBar", "CageRow", "CalmButton", Steps.text("Cage breaking! Use Calm!") },
		seed = at(Steps.wild, moods(6, 0, { cart = BREAKING })),
	},
	{
		name = "Hud.CageBreakingAlone",
		shows = { "SleepBar", "CageRow", Steps.text("Cage breaking! Run home!") },
		seed = at(Steps.wild, moods(1, 0, { cart = BREAKING, calmCharges = 0 })),
	},
	{
		name = "Hud.AwakeAtHome",
		shows = { "SleepBar", "CageRow", "CalmButton" },
		seed = at(Steps.home, moods(6, 0)),
	},
	{
		name = "Hud.CartWaiting",
		shows = { "Countdown", "RepairButton" },
		hides = { "Broken" },
		seed = at(Steps.cart, Steps.trip(0, { cart = WAITING, coins = 100 })),
	},
	{
		name = "Hud.BarrierPoor",
		shows = { "BarrierHint" },
		seed = at(Steps.barrier, Steps.trip(0, { coins = 1200, biomes = { "Meadow" } })),
	},
	{
		name = "Hud.BarrierReady",
		shows = { "BarrierHint" },
		seed = at(Steps.barrier, Steps.trip(0, { coins = 60000, biomes = { "Meadow" } })),
	},
	{
		name = "Hud.SecondChanceSix",
		shows = { "SecondChanceButton", "SleepBar", "CageRow" },
		hides = { "TutorialHint" },
		seed = chanceSix,
	},
	{
		name = "Hud.SecondChanceSixPhone",
		-- Where there is no room for both.
		on = { "Small", "Notch" },
		shows = { "SecondChanceButton" },
		hides = { "Announcement", "TutorialHint" },
		seed = chanceSix,
	},
	{
		name = "Hud.SecondChanceAsked",
		shows = { "SecondChanceButton" },
		seed = at(Steps.wild, escape(1, true)),
	},
	{
		name = "Hud.TutorialTraining",
		shows = { "TutorialHint", "TreadmillPrompt", "EnergyDrinkButton" },
		seed = at(Steps.treadmill, {
			plot = 1,
			coins = 0,
			speed = 40,
			tutorial = { step = 4, goal = "train" },
			training = { speed = 40, at = 1000, rate = 5, boostedUntil = 0 },
		}),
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
	{
		-- All there may be at the right of a phone: the counters, the bar of the rebirth and the clock.
		name = "Hud.TrainingAtNight",
		shows = {
			"TreadmillPrompt",
			"TrainingGoal",
			"EnergyDrinkButton",
			"CoinsCounter",
			"SpeedCounter",
			"RebirthMeter",
			"NightClock",
		},
		seed = function(harness: Harness)
			harness.ownPosition = Steps.treadmill
			local startsAt = NightRules.spanOf(1)
			Steps.push(harness, { biomes = { "Meadow" }, pen = Steps.pen(4) })
			Steps.push(harness, {
				plot = 1,
				goals = 1,
				rebirths = 9,
				coins = 5200,
				speed = 90,
				training = { speed = 90, at = 1000, rate = 5, boostedUntil = 0 },
				drinkUntil = harness.clock:now() + 125,
				nightShift = startsAt + NightConfig.FallSeconds + 1 - harness.clock:now(),
			})
		end,
	},
	{
		-- The time a drink has left, away from the treadmill, beside those four.
		name = "Hud.DrinkAway",
		shows = { "EnergyDrinkButton", "RebirthMeter", "NightClock" },
		hides = { "DrinkButton" },
		seed = function(harness: Harness)
			harness.ownPosition = Steps.home
			local drinkUntil = harness.clock:now() + 125
			Steps.push(harness, { plot = 1, goals = 5, coins = 5200, drinkUntil = drinkUntil })
		end,
	},
	{
		name = "Hud.TutorialCarrying",
		shows = { "TutorialHint", "SleepBar" },
		seed = at(Steps.wild, moods(1, 90, { tutorial = { step = 5, goal = "bring" } })),
	},
	{
		name = "Hud.TutorialUpgrade",
		shows = { "TutorialHint" },
		seed = at(Steps.home, { plot = 1, coins = 500, tutorial = { step = 6, goal = "upgrade" } }),
	},
	{
		name = "Hud.Toasts",
		shows = { "Toast", "SleepBar" },
		seed = function(harness: Harness)
			harness.ownPosition = Steps.wild
			Steps.push(harness, Steps.trip(2))
			local Toast = require(StarterPlayer.StarterPlayerScripts.Client.UI.Primitives.Toast)
			Toast.show("Not enough coins!", "bad")
			Toast.show("Swamp is open! Walk right in!", "good")
			-- The longest of Copy.
			Toast.show("Still no room. Sell the new beast instead.", "bad")
		end,
	},
	{
		-- Everybody is at it, beside the giant.
		name = "Hud.GiantOfEight",
		shows = { "GiantBar", "Eye", "CalmButton", "NightClock" },
		hides = { "GoalLine", "GiantLine" },
		seed = at(GiantSteps.light(), {
			plot = 1,
			goals = 3,
			coins = 5200,
			speed = 640,
			giant = GiantSteps.view({
				goal = 95,
				bar = { value = 40, at = 1000, rate = 8 },
				calming = true,
				helped = 2,
			}),
		}),
	},
	{
		name = "Hud.GiantFar",
		shows = { "GiantBar", "Arrow" },
		hides = { "CalmButton" },
		seed = at(Steps.home, { plot = 1, giant = GiantSteps.view({ name = "Salamander" }) }),
	},
	{
		name = "Hud.GiantCarrying",
		shows = { "GiantLine", "SleepBar", "CageRow", "CalmButton" },
		hides = { "GiantBar" },
		seed = at(GiantSteps.light(), Steps.trip(6, { giant = GiantSteps.view() })),
	},
	{
		name = "Hud.StarFalls",
		shows = { "NightClock", "CoinsCounter", Steps.text("A star is falling on Meadow!") },
		apart = { "NightClock", "CoinsCounter", "WonderNotice/Line" },
		seed = star(nil, nil),
	},
	{
		name = "Hud.StarFallsCarrying",
		shows = { "NightClock", "SleepBar", Steps.text("A star is falling on Meadow!") },
		apart = { "NightClock", "SleepBar", "WonderNotice/Line" },
		seed = star(nil, Steps.trip(6)),
	},
	{
		-- With the Calm button and the bars there.
		name = "Hud.ShadowComesCarrying",
		shows = { "SleepBar", "CalmButton", Steps.text("Shadow Snowdrift Snorer") },
		apart = { "NightClock", "SleepBar", "WonderNotice/Title", "WonderNotice/Line" },
		seed = shadow(Steps.trip(6)),
	},
	{
		-- The longest name there is.
		name = "Hud.StarMade",
		shows = { "NightClock", Steps.text("The star made a Crystal Snowdrift Snorer!") },
		apart = { "NightClock", "CoinsCounter", "WonderNotice/Line" },
		seed = star("Crystal", nil),
	},
	{
		name = "Hud.ShadowComes",
		shows = { "NightClock", Steps.text("Shadow Snowdrift Snorer") },
		apart = { "NightClock", "CoinsCounter", "WonderNotice/Title", "WonderNotice/Line" },
		seed = shadow(nil),
	},
	{
		name = "Hud.IndexNew",
		shows = { "Mark" },
		seed = function(harness: Harness)
			harness.ownPosition = Steps.home
			local function collect(count: number)
				local obtained = {}
				for index, id in { "meadow_common", "meadow_uncommon" } do
					if index <= count then
						obtained[id] = { Normal = true }
					end
				end
				Steps.push(harness, { collection = { obtained = obtained, claimed = {} } })
			end
			collect(1)
			collect(2)
		end,
	},
}
table.freeze(MOMENTS)

return MOMENTS
