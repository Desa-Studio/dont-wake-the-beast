--!strict
-- GoodRequests: for each action that changes something, a request that the server takes, in the server
-- of Scene. The security specs send it twice, and look at what it does to the neighbour.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Scene = require(ReplicatedStorage.Tests.security.Scene)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local CollectionSteps = require(ReplicatedStorage.Tests.server.Services.CollectionSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)
local EscapeSteps = require(ReplicatedStorage.Tests.server.Services.Trip.EscapeSteps)

type Scene = Scene.Scene

local GoodRequests = {}

-- Enough to pay for everything twice.
local RICH: PenSteps.Saved = { coins = 1e9, speed = 1e6 }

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
	ClaimCollectionReward = {
		saved = { collection = CollectionSteps.meadow() },
		arrange = with({ biome = "Meadow" }),
	},
	SetSettings = { arrange = with({ music = false }) },
}
GoodRequests.byAction = byAction

return GoodRequests
