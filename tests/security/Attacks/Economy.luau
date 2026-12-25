--!strict
-- Attacks on the pen, the coins, the treadmill, the rebirth and the collection.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Codes = require(ReplicatedStorage.Shared.Config.Codes)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local Scene = require(ReplicatedStorage.Tests.security.Scene)
local AttackTypes = require(ReplicatedStorage.Tests.security.Attacks.AttackTypes)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

type Attack = AttackTypes.Attack
type Scene = Scene.Scene

-- Coins for anything the game sells.
local RICH = 1e9

-- A request that needs nothing before it.
local function with(args: Scene.Args): (scene: Scene) -> Scene.Args
	return function(): Scene.Args
		return args
	end
end

local function ontoOwnTreadmill(scene: Scene): Scene.Args
	Scene.put(scene, Scene.ownPlot(scene).treadmill)
	return {}
end

local function ontoNeighbourTreadmill(scene: Scene): Scene.Args
	Scene.put(scene, Scene.neighbourPlot(scene).treadmill)
	return {}
end

local function carryingOntoTreadmill(scene: Scene): Scene.Args
	PenSteps.carry(scene.h, scene.player, scene.session)
	return ontoOwnTreadmill(scene)
end

local PEN: PenSteps.Saved = {
	beasts = {
		{ species = "meadow_common" },
		{ species = "meadow_common", mutation = "Golden" },
		{ species = "swamp_rare", size = "Large" },
	},
}
local SELL = "SellBeast"
local sales: { Attack } = {
	{
		name = "a sale of a dearer species",
		action = SELL,
		code = "no_such_beast",
		saved = PEN,
		arrange = with({ index = 1, species = "canyon_epic" }),
	},
	{
		name = "a sale with a mutation the beast lacks",
		action = SELL,
		code = "no_such_beast",
		saved = PEN,
		arrange = with({ index = 1, species = "meadow_common", mutation = "Golden" }),
	},
	{
		name = "a sale without the mutation the beast has",
		action = SELL,
		code = "no_such_beast",
		saved = PEN,
		arrange = with({ index = 2, species = "meadow_common" }),
	},
	{
		name = "a sale of another size",
		action = SELL,
		code = "no_such_beast",
		saved = PEN,
		arrange = with({ index = 3, species = "swamp_rare", size = "Small" }),
	},
	{
		name = "a sale of a beast only the neighbour has",
		action = SELL,
		code = "no_such_beast",
		arrange = with({ index = 1, species = "meadow_rare" }),
	},
}

local purchases: { Attack } = {
	{
		name = "an upgrade without coins",
		action = "BuyUpgrade",
		code = "no_coins",
		arrange = with({ name = "Pen" }),
	},
	{
		name = "an upgrade of a cart they do not have",
		action = "BuyUpgrade",
		code = "needs_cart",
		saved = { coins = RICH },
		arrange = with({ name = "Cage" }),
	},
	{
		name = "an upgrade above the last level",
		action = "BuyUpgrade",
		code = "max_level",
		saved = {
			coins = RICH,
			upgrades = { Pen = 4, Feeder = 0, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 },
		},
		arrange = with({ name = "Pen" }),
	},
	{
		name = "an Energy Drink without coins",
		action = "BuyEnergyDrink",
		code = "no_coins",
		arrange = with({}),
	},
	{
		name = "a biome without coins",
		action = "BuyBiome",
		code = "no_coins",
		arrange = with({ name = "Swamp" }),
	},
	{
		name = "a biome before the one in front of it",
		action = "BuyBiome",
		code = "needs_previous",
		saved = { coins = RICH },
		arrange = with({ name = "Canyon" }),
	},
	{
		name = "a biome they have",
		action = "BuyBiome",
		code = "already_open",
		saved = { coins = RICH, biomes = { "Swamp" } },
		arrange = with({ name = "Swamp" }),
	},
}

local MOUNT = "TreadmillMount"
local trainings: { Attack } = {
	{
		name = "a training from outside the treadmill",
		action = MOUNT,
		code = "too_far",
		arrange = with({}),
	},
	{
		name = "a training on the treadmill of the neighbour",
		action = MOUNT,
		code = "too_far",
		arrange = ontoNeighbourTreadmill,
	},
	{
		name = "a training with a beast in the arms",
		action = MOUNT,
		code = "carrying",
		arrange = carryingOntoTreadmill,
	},
	{
		name = "a training of a dead player",
		action = MOUNT,
		code = "not_ready",
		arrange = function(scene: Scene): Scene.Args
			local character = assert(scene.player.Character, "expected a character")
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			assert(humanoid, "expected a Humanoid").Health = 0
			return ontoOwnTreadmill(scene)
		end,
	},
}

table.insert(trainings, {
	name = "a bubble as soon as they train",
	action = "PopBubble",
	code = "not_ready",
	arrange = function(scene: Scene): Scene.Args
		ontoOwnTreadmill(scene)
		Scene.must(scene, MOUNT)
		return { bubble = 1 }
	end,
})

local READY: PenSteps.Saved = { coins = RICH, speed = 1e6 }
local rebirths: { Attack } = {
	{
		name = "a rebirth without Speed",
		action = "Rebirth",
		code = "needs_speed",
		saved = { coins = RICH },
		arrange = with({}),
	},
	{
		name = "a rebirth without coins",
		action = "Rebirth",
		code = "needs_coins",
		saved = { speed = 1e6 },
		arrange = with({}),
	},
	{
		name = "a rebirth with a beast in the arms",
		action = "Rebirth",
		code = "carrying",
		saved = READY,
		arrange = function(scene: Scene): Scene.Args
			PenSteps.carry(scene.h, scene.player, scene.session)
			return {}
		end,
	},
	{
		name = "a rebirth in the middle of a training",
		action = "Rebirth",
		code = "training",
		saved = READY,
		arrange = function(scene: Scene): Scene.Args
			ontoOwnTreadmill(scene)
			Scene.must(scene, MOUNT)
			return {}
		end,
	},
	{
		name = "a rebirth after the last one",
		action = "Rebirth",
		code = "max_rebirths",
		saved = { coins = RICH, speed = 1e7, rebirths = 10 },
		arrange = with({}),
	},
}

local CLAIM = "ClaimCollectionReward"
local claims: { Attack } = {
	{
		name = "the reward of a biome with three of its species",
		action = CLAIM,
		code = "incomplete",
		saved = {
			collection = {
				meadow_common = { Normal = true },
				meadow_uncommon = { Normal = true },
				meadow_rare = { Normal = true },
			},
		},
		arrange = with({ biome = "Meadow" }),
	},
	{
		name = "the reward of a biome twice",
		action = CLAIM,
		code = "already_claimed",
		saved = {
			collection = {
				meadow_common = { Normal = true },
				meadow_uncommon = { Normal = true },
				meadow_rare = { Normal = true },
				meadow_epic = { Normal = true },
			},
			collectionClaimed = { Meadow = true },
		},
		arrange = with({ biome = "Meadow" }),
	},
}

local FIND = "ClaimSpeciesReward"
local finds: { Attack } = {
	{
		name = "the reward of a species that was never delivered",
		action = FIND,
		code = "incomplete",
		saved = { collection = { meadow_common = { Normal = true } } },
		arrange = with({ species = "meadow_epic" }),
	},
	{
		name = "the reward of a species twice",
		action = FIND,
		code = "already_claimed",
		saved = { collection = { meadow_common = { Normal = true } }, collectionDue = {} },
		arrange = with({ species = "meadow_common" }),
	},
	{
		name = "the reward of a species the game does not have",
		action = FIND,
		code = "incomplete",
		saved = { collectionDue = { moon_common = { Normal = true } } },
		arrange = with({ species = "moon_common" }),
	},
}

local GOAL = "ClaimGoal"
local goals: { Attack } = {
	{
		name = "the coins of a goal that is not met",
		action = GOAL,
		code = "incomplete",
		saved = { beasts = PenSteps.beasts(3, "meadow_common") },
		arrange = with({ goal = 1 }),
	},
	{
		name = "the coins of a goal further on, which is met",
		action = GOAL,
		code = "wrong_goal",
		saved = { speed = 5000 },
		arrange = with({ goal = 2 }),
	},
	{
		name = "the coins of a goal twice",
		action = GOAL,
		code = "wrong_goal",
		saved = { beasts = PenSteps.beasts(4, "meadow_common"), goalsDone = 1 },
		arrange = with({ goal = 1 }),
	},
	{
		name = "the coins of a goal in the middle of the tutorial",
		action = GOAL,
		code = "wrong_goal",
		saved = { beasts = PenSteps.beasts(4, "meadow_common"), tutorialStep = 2 },
		arrange = with({ goal = 1 }),
	},
}

local REDEEM = "RedeemCode"
-- The live config has FAKECODE, which works, and FAKEOLD, which is over.
local function withCodes(h: ServerHarness.Harness)
	local now = h.wallNow()
	h.giftCodes:publish({
		FAKECODE = { chances = 1, endsAt = now + 3600 },
		FAKEOLD = { chances = 1, endsAt = now },
	})
end
local gifts: { Attack } = {
	{
		name = "a code that does not exist",
		action = REDEEM,
		code = "unknown_code",
		before = withCodes,
		arrange = with({ code = "FAKENONE" }),
	},
	{
		name = "a code that is over",
		action = REDEEM,
		code = "expired",
		before = withCodes,
		arrange = with({ code = "FAKEOLD" }),
	},
	{
		name = "a code they used",
		action = REDEEM,
		code = "already_redeemed",
		saved = { codes = { "FAKECODE" } },
		before = withCodes,
		arrange = with({ code = "FAKECODE" }),
	},
	{
		name = "a code after too many wrong ones",
		action = REDEEM,
		code = "too_many",
		before = withCodes,
		arrange = function(scene: Scene): Scene.Args
			for index = 1, Codes.Guesses do
				ServerHarness.act(scene.h, scene.session, REDEEM, { code = `FAKEGUESS{index}` })
				ServerHarness.step(scene.h, 1)
			end
			return { code = "FAKECODE" }
		end,
	},
}

local FOLLOW = "SetCompanion"
local companions: { Attack } = {
	{
		name = "a companion they do not have",
		action = FOLLOW,
		code = "no_such_beast",
		saved = PEN,
		arrange = with({ species = "volcano_legendary", mutation = "Shadow" }),
	},
	{
		name = "a companion of a species that does not exist",
		action = FOLLOW,
		code = "no_such_beast",
		saved = PEN,
		arrange = with({ species = "nobody" }),
	},
	{
		name = "a companion with a mutation theirs does not have",
		action = FOLLOW,
		code = "no_such_beast",
		saved = PEN,
		arrange = with({ species = "swamp_rare", mutation = "Shadow" }),
	},
	{
		name = "a companion only the neighbour has",
		action = FOLLOW,
		code = "no_such_beast",
		saved = PEN,
		arrange = with({ species = "meadow_rare" }),
	},
}

local lists: { { Attack } } =
	{ sales, purchases, trainings, rebirths, claims, finds, goals, gifts, companions }

return lists
