--!strict
-- Clean: the moments of the game in which the HUD is counted (spec 011, AA), each as a player past the
-- tutorial has it, with the pieces that serve then, and no other, on a phone and on a
-- bigger screen.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local NightConfig = require(ReplicatedStorage.Shared.Config.Night)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local GiantSteps = require(ReplicatedStorage.Tests.client.GiantSteps)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)
local tripsDone = require(ReplicatedStorage.Tests.fixtures.TripsDone)
local Steps = require(script.Parent.Steps)

local UI = StarterPlayer.StarterPlayerScripts.Client.UI

type Harness = ClientHarness.Harness
type Values = { [string]: unknown }

export type Moment = {
	read name: string,
	read seed: (harness: Harness) -> (),
	-- The pieces of the HUD, in alphabetical order, on a phone and on a tablet or a PC.
	read phone: string,
	read big: string,
}

local PLAZA = Vector3.new(0, 3, -WorldConfig.PlazaDepth / 2)
local MEADOW = Vector3.new(0, 3, -WorldLayout.biome("Meadow").start - 120)
-- Longer than the name of a biome takes to leave.
local NAMED = 4
-- Half way from a night to the next one.
local MIDDAY = 120

-- The first night from the one the clock starts in on that is `kind`: what each one brings goes by lot.
local function nightOf(kind: NightRules.Kind): number
	local index = 3
	while NightRules.kindOf(index) ~= kind do
		index += 1
	end
	return index
end

-- Moves the clock of the night to `into` seconds after the first one that is `kind` begins to fall.
local function goTo(harness: Harness, kind: NightRules.Kind, into: number)
	local startsAt = NightRules.spanOf(nightOf(kind))
	Steps.push(harness, { nightShift = startsAt + into - harness.clock:now() })
	ClientHarness.advance(harness, 0.3)
end

-- What a player has who has been playing for a while.
local function player(more: Values): Values
	local values: Values = {
		plot = 1,
		-- The next one is a biome: nothing to claim, and nothing to do about it on the treadmill.
		goals = 7,
		rebirths = 1,
		coins = 5200,
		speed = 640,
		calmCharges = 2,
		biomes = { "Meadow" },
		pen = Steps.pen(4),
	}
	for key, value in more do
		values[key] = value
	end
	return values
end

-- The state of a player at `place`, by day and far from any night, with `more`, `count` beasts in the arms or in the cart and whatever
-- `after` does.
local function at(
	place: Vector3,
	more: Values,
	after: ((harness: Harness) -> ())?
): (harness: Harness) -> ()
	return function(harness: Harness)
		harness.here, harness.ownPosition = place, place
		Steps.push(harness, player(more))
		goTo(harness, "Normal", MIDDAY)
		for _ = 1, NAMED / 0.25 do
			harness.clock:advance(0.25)
			harness.frame:Fire(0.25)
		end
		if after then
			after(harness)
		end
	end
end

local TRAINING: Values = { speed = 640, at = 1000, rate = 5, boostedUntil = 0 }

local CLEAN: { Moment } = {
	{
		name = "Plaza",
		phone = "CoinsCounter GoalLine IndexButton MoreButton OpenShop SpeedCounter SprintButton",
		big = "CoinsCounter GoalLine IndexButton MoreButton NightClock OpenShop RebirthMeter SpeedCounter SprintButton",
		seed = at(PLAZA, {}),
	},
	{
		name = "Pen",
		phone = "CoinsCounter GoalLine IndexButton MoreButton OpenShop RebirthMeter SpeedCounter",
		big = "CoinsCounter GoalLine IndexButton MoreButton NightClock OpenShop RebirthMeter SpeedCounter",
		seed = at(Steps.home, {}),
	},
	{
		-- The coins of the absence are said by the line, and by no other piece.
		name = "Back at the pen",
		phone = "CoinsCounter GoalLine IndexButton MoreButton OpenShop RebirthMeter SpeedCounter",
		big = "CoinsCounter GoalLine IndexButton MoreButton NightClock OpenShop RebirthMeter SpeedCounter",
		seed = at(Steps.home, {
			absence = { coins = 393100, seconds = 7200, isMost = true },
			uncollected = { value = 393100, at = 1000, rate = 0 },
		}, function()
			-- The notice of the coins comes, and goes.
			local Toast = require(UI.Primitives.Toast)
			for _, isThere in { true, false } do
				local isSo = Stage.waitFor(function(): boolean
					return Toast.isShowing() == isThere
				end)
				assert(isSo, `expected the notice of the coins, there: {isThere}`)
			end
		end),
	},
	{
		name = "Beside the treadmill",
		phone = "CoinsCounter GoalLine MoreButton OpenShop RebirthMeter SpeedCounter TreadmillPrompt",
		big = "CoinsCounter EnergyDrinkButton GoalLine IndexButton MoreButton NightClock OpenShop RebirthMeter SpeedCounter TreadmillPrompt",
		seed = at(Steps.treadmill, {}),
	},
	{
		-- Who got on with something to do elsewhere, a first nap, wants to train: on a phone it folds beside the menu, as out in a
		-- biome.
		name = "Training",
		phone = "CoinsCounter EnergyDrinkButton GoalTile MoreButton SpeedCounter TrainingGoal TreadmillPrompt",
		big = "CoinsCounter EnergyDrinkButton GoalLine IndexButton MoreButton NightClock OpenShop RebirthMeter SpeedCounter TrainingGoal TreadmillPrompt",
		seed = at(Steps.treadmill, {}, function(harness: Harness)
			Steps.push(harness, { training = TRAINING })
			ClientHarness.advance(harness, 0.3)
		end),
	},
	{
		-- Who has just collected what they trained for, and has a trip to do: nothing tells them to go on.
		name = "Training done",
		phone = "CoinsCounter EnergyDrinkButton GoalLine MoreButton OpenShop SpeedCounter TreadmillPrompt",
		big = "CoinsCounter EnergyDrinkButton GoalLine IndexButton MoreButton NightClock OpenShop RebirthMeter SpeedCounter TreadmillPrompt",
		seed = at(Steps.treadmill, {
			goals = 8,
			goalTally = tripsDone({ "nap" }),
			biomes = { "Meadow", "Swamp" },
		}, function(harness: Harness)
			Steps.push(harness, { training = TRAINING })
			ClientHarness.advance(harness, 0.3)
			Steps.push(harness, { goals = 9 })
			ClientHarness.advance(harness, 0.3)
		end),
	},
	{
		name = "Biome",
		phone = "GoalTile MoreButton SprintButton",
		big = "CoinsCounter GoalLine IndexButton MoreButton NightClock OpenShop RebirthMeter SpeedCounter SprintButton",
		seed = at(MEADOW, {}),
	},
	{
		name = "Beside a beast",
		phone = "CaptureButton GoalTile MoreButton SprintButton",
		big = "CaptureButton CoinsCounter GoalLine IndexButton MoreButton NightClock OpenShop RebirthMeter SpeedCounter SprintButton",
		seed = at(MEADOW, {}, function(harness: Harness)
			ClientHarness.beast(harness, "Sleeping", Vector3.new(3, 0, 0))
			ClientHarness.check(harness)
		end),
	},
	{
		name = "Carrying one",
		phone = "CalmButton SleepBar.Row SprintButton",
		big = "CalmButton NightClock SleepBar.Row SprintButton",
		seed = at(MEADOW, { trip = Steps.trip(1).trip }),
	},
	{
		name = "With the cart",
		phone = "CalmButton CartHud.CageRow SleepBar.Row SprintButton",
		big = "CalmButton CartHud.CageRow NightClock SleepBar.Row SprintButton",
		seed = at(MEADOW, Steps.trip(4)),
	},
	{
		name = "Night in the biome",
		phone = "GoalTile MoreButton NightClock SprintButton",
		big = "CoinsCounter GoalLine IndexButton MoreButton NightClock OpenShop RebirthMeter SpeedCounter SprintButton",
		seed = at(MEADOW, {}, function(harness: Harness)
			goTo(harness, "Normal", NightConfig.FallSeconds + 1)
		end),
	},
	{
		-- Half of all the nights are one, and it counts until the next: on a phone the golden beasts say so.
		name = "In the middle of a Golden Moon",
		phone = "GoalTile MoreButton SprintButton",
		big = "CoinsCounter GoalLine IndexButton MoreButton NightClock OpenShop RebirthMeter SpeedCounter SprintButton",
		seed = at(MEADOW, {}, function(harness: Harness)
			goTo(harness, "Golden", MIDDAY)
		end),
	},
	{
		name = "Giant",
		phone = "CalmButton GiantBar MoreButton SprintButton",
		big = "CalmButton CoinsCounter GiantBar IndexButton MoreButton NightClock OpenShop RebirthMeter SpeedCounter SprintButton",
		seed = at(GiantSteps.light(), {}, function(harness: Harness)
			Steps.push(harness, { giant = GiantSteps.view({ goal = 95 }) })
			ClientHarness.advance(harness, 0.3)
		end),
	},
	{
		name = "Mother behind",
		phone = "CalmButton SleepBar.Row SprintButton TripNews",
		big = "CalmButton NightClock SleepBar.Row SprintButton TripNews",
		seed = at(MEADOW, { trip = Steps.trip(1).trip }, function(harness: Harness)
			ClientHarness.notice(harness, { kind = "guard", event = "woke" })
			ClientHarness.advance(harness, 0.3)
		end),
	},
}
table.freeze(CLEAN)

return CLEAN
