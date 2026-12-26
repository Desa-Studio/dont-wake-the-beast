--!strict
-- GoodRequests: for each action a request that the server takes, in the server of Scene. The security
-- specs look at what it does to the neighbour, and send twice those that never run twice.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local PeddlerRules = require(ReplicatedStorage.Shared.Rules.PeddlerRules)
local Scene = require(ReplicatedStorage.Tests.security.Scene)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local CollectionSteps = require(ReplicatedStorage.Tests.server.Services.CollectionSteps)
local GiantSteps = require(ReplicatedStorage.Tests.server.Services.Giant.GiantSteps)
local PeddlerSteps = require(ReplicatedStorage.Tests.server.Services.PeddlerSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)
local EscapeSteps = require(ReplicatedStorage.Tests.server.Services.Trip.EscapeSteps)

type Scene = Scene.Scene

local GoodRequests = {}

-- Enough to pay for everything twice.
local RICH: PenSteps.Saved = { coins = 1e9, speed = 1e6 }
-- The rebirths that give the first cart, which comes in hitched.
local WITH_CART: PenSteps.Saved = { rebirths = 2 }

local function with(args: Scene.Args): (scene: Scene) -> Scene.Args
	return function(): Scene.Args
		return args
	end
end

local function selling(key: string): (h: ServerHarness.Harness) -> ()
	return function(h: ServerHarness.Harness)
		h.marketplace:sell(key)
	end
end

local function held(scene: Scene): Scene.Args
	local beastId = Scene.sleeper(scene)
	Scene.must(scene, "CaptureStart", { beastId = beastId })
	scene.h.clock:advance(TripConfig.CaptureHoldSeconds)
	return { beastId = beastId }
end

local function restless(scene: Scene): Scene.Args
	CartSteps.capture(scene.h, scene.session)
	ServerHarness.run(scene.h, 3)
	return {}
end

local function atTheDoor(scene: Scene): Scene.Args
	PenSteps.carryHome(scene.h, scene.player, scene.session)
	return { index = 1, species = "meadow_common" }
end

local function inTheWindow(scene: Scene): Scene.Args
	EscapeSteps.open(scene.h, scene.player, scene.session)
	return {}
end

local function training(scene: Scene): Scene.Args
	Scene.put(scene, Scene.ownPlot(scene).treadmill)
	Scene.must(scene, "TreadmillMount")
	return {}
end

local function withBubble(scene: Scene): Scene.Args
	training(scene)
	ServerHarness.run(scene.h, Treadmill.Bubbles.Every + 1)
	return { bubble = 1 }
end

-- By action: who asks for it, with what, and what happens before.
local byAction: { [string]: Scene.Setup } = {
	CaptureStart = {
		arrange = function(scene: Scene): Scene.Args
			return { beastId = Scene.sleeper(scene) }
		end,
	},
	CaptureFinish = { arrange = held },
	CalmStart = { arrange = restless },
	SellBeast = {
		saved = { beasts = PenSteps.beasts(3, "meadow_common") },
		arrange = with({ index = 1, species = "meadow_common" }),
	},
	ResolveFullPen = {
		saved = { beasts = PenSteps.beasts(10, "meadow_common") },
		arrange = atTheDoor,
	},
	BuyUpgrade = { saved = RICH, arrange = with({ name = "Pen" }) },
	PopBubble = { arrange = withBubble },
	BuyEnergyDrink = { saved = RICH, arrange = with({}) },
	Rebirth = { saved = RICH, arrange = with({}) },
	CartRepair = {
		saved = { coins = 1e9, rebirths = 2, cartBroken = true },
		arrange = with({}),
	},
	BuyBiome = { saved = RICH, arrange = with({ name = "Swamp" }) },
	BuyProduct = { before = selling("SpeedX2"), arrange = with({ key = "SpeedX2" }) },
	BuyPass = { before = selling("Vip"), arrange = with({ key = "Vip" }) },
	SecondChanceRequest = { before = selling("SecondChance"), arrange = inTheWindow },
	SecondChanceDecline = { before = selling("SecondChance"), arrange = inTheWindow },
	ClaimCollectionReward = {
		saved = { collection = CollectionSteps.meadow() },
		arrange = with({ biome = "Meadow" }),
	},
	ClaimSpeciesReward = {
		saved = {
			collection = CollectionSteps.meadow(),
			collectionDue = { meadow_epic = { Normal = true } },
		},
		arrange = with({ species = "meadow_epic" }),
	},
	SetSettings = { arrange = with({ music = false }) },
	ClaimGoal = {
		saved = { beasts = PenSteps.beasts(5, "meadow_common") },
		arrange = with({ goal = 1 }),
	},
	RedeemCode = {
		before = function(h: ServerHarness.Harness)
			h.giftCodes:publish({
				FAKECODE = { share = 1, chances = 1, endsAt = h.wallNow() + 3600 },
			})
		end,
		arrange = with({ code = "FAKECODE" }),
	},
	DreamBed = {
		saved = { beasts = { { species = "meadow_common" } } },
		arrange = with({ index = 1, species = "meadow_common", on = true }),
	},
	BuyFromPeddler = {
		saved = RICH,
		arrange = function(scene: Scene): Scene.Args
			PeddlerSteps.open(scene.h)
			PeddlerSteps.toHim(scene.h, scene.session)
			return { visit = PeddlerRules.at(scene.h.ctx.Night.now()).visit, shelf = 2 }
		end,
	},
	SetCompanion = {
		saved = { beasts = { { species = "meadow_epic" }, { species = "meadow_common" } } },
		arrange = with({ species = "meadow_common" }),
	},
}
GoodRequests.byAction = byAction

local function calming(scene: Scene): Scene.Args
	restless(scene)
	Scene.must(scene, "CalmStart")
	return {}
end

-- The same for the actions that may run twice: they say how something is, on or off.
local repeatable: { [string]: Scene.Setup } = {
	CaptureCancel = {
		arrange = function(scene: Scene): Scene.Args
			Scene.must(scene, "CaptureStart", { beastId = Scene.sleeper(scene) })
			return {}
		end,
	},
	CalmCancel = { arrange = calming },
	SprintSet = { arrange = with({ on = true }) },
	TreadmillMount = {
		arrange = function(scene: Scene): Scene.Args
			Scene.put(scene, Scene.ownPlot(scene).treadmill)
			return {}
		end,
	},
	TreadmillDismount = { arrange = training },
	CartTakeOut = {
		saved = WITH_CART,
		arrange = function(scene: Scene): Scene.Args
			Scene.must(scene, "CartPark")
			return {}
		end,
	},
	CartPark = { saved = WITH_CART, arrange = with({}) },
	PromptClosed = {
		before = selling("SpeedX2"),
		arrange = function(scene: Scene): Scene.Args
			Scene.must(scene, "BuyProduct", { key = "SpeedX2" })
			return { key = "SpeedX2", isPurchased = false }
		end,
	},
	GiantCalm = {
		arrange = function(scene: Scene): Scene.Args
			GiantSteps.wake(scene.h, "Bull")
			GiantSteps.put(scene.h, scene.session, GiantSteps.light("Bull", 1))
			return { on = true }
		end,
	},
}
GoodRequests.repeatable = repeatable

return GoodRequests
