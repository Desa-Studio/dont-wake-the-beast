--!strict
-- Tests for a request that arrives twice with the same opId (E09): the same answer, a single effect.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Actions = require(ReplicatedStorage.Shared.Infra.Net.Actions)
local Scene = require(ReplicatedStorage.Tests.security.Scene)
local Snapshot = require(ReplicatedStorage.Tests.security.Snapshot)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local CollectionSteps = require(ReplicatedStorage.Tests.server.Services.CollectionSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)
local EscapeSteps = require(ReplicatedStorage.Tests.server.Services.Trip.EscapeSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Scene = Scene.Scene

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

-- For each mutating action, a request that goes through.
local GOOD: { [string]: Scene.Setup } = {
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
-- The hold in progress is kept by nobody a snapshot can ask: it has a test of its own.
local UNSEEN = "CaptureStart"

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("A request that arrives twice", function()
	for name, setup in GOOD do
		it(`gives {name} the same answer and a single effect`, function()
			local scene = Scene.enter(h, setup)
			local args = setup.arrange(scene)
			local before = Snapshot.of(h)

			local first = h.ctx.NetRouter.dispatch(scene.session, name, args, "twice")
			local after, writes = Snapshot.of(h), Snapshot.listen(h)
			local second = h.ctx.NetRouter.dispatch(scene.session, name, args, "twice")

			expect(first.ok).toBe(true)
			if name ~= UNSEEN then
				expect(after).never.toEqual(before)
			end
			expect(second).toEqual(first)
			expect(Snapshot.of(h)).toEqual(after)
			expect(writes).toEqual({})
		end)
	end

	it("is tried with every action that changes something", function()
		for name, action in Actions do
			expect({ name, GOOD[name] ~= nil }).toEqual({ name, action.mutating })
		end
	end)
end)

describe("A repeat that arrives late", function()
	it("does not bring back a setting that changed since", function()
		local scene = Scene.enter(h, GOOD.SetSettings)
		local dispatch = h.ctx.NetRouter.dispatch
		dispatch(scene.session, "SetSettings", { music = false }, "off")
		dispatch(scene.session, "SetSettings", { music = true }, "on")

		dispatch(scene.session, "SetSettings", { music = false }, "off")

		expect(assert(scene.session.profile).settings.music).toBe(true)
	end)

	it("does not start a hold over again", function()
		local scene = Scene.enter(h, GOOD.CaptureStart)
		local args = { beastId = Scene.sleeper(scene) }
		local dispatch = h.ctx.NetRouter.dispatch
		dispatch(scene.session, "CaptureStart", args, "hold")
		h.clock:advance(TripConfig.CaptureHoldSeconds / 2)

		dispatch(scene.session, "CaptureStart", args, "hold")
		h.clock:advance(TripConfig.CaptureHoldSeconds / 2)

		expect(ServerHarness.act(h, scene.session, "CaptureFinish", args).ok).toBe(true)
	end)
end)
