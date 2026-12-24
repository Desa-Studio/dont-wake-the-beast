--!strict
-- Tests for InviteOffer (spec 007, I1-T4): where and when the offer to bring a friend shows.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Invites)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local offer: ClientContext.ScreenHandle
local goal: ClientContext.ScreenHandle
local watch: Probe.Watch

local function push(values: { [string]: unknown })
	ShopSteps.pushRaw(harness, values)
end

-- Something good happens and its party ends.
local function reachOffer()
	push({ rebirths = 1 })
	for _ = 1, (Config.WaitSeconds + 1) * 2 do
		ClientHarness.advance(harness, 0.5)
	end
end

local function isShown(screen: ClientContext.ScreenHandle): boolean
	return (screen.instance :: Frame).Visible
end

beforeEach(function()
	jest.resetModules()
	watch = Probe.watch()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	goal = require(UI.Hud.GoalLine).build(stage, ctx)
	offer = require(UI.Hud.InviteOffer).build(stage, ctx)
	push({ goals = 1, pen = {}, rebirths = 0, speed = 0, coins = 0, friends = 0 })
end)

afterEach(function()
	offer.destroy()
	goal.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

describe("InviteOffer", function()
	it("takes the place of the goal while it shows, and gives it back", function()
		expect({ isShown(offer), isShown(goal) }).toEqual({ false, true })
		reachOffer()
		expect({ isShown(offer), isShown(goal) }).toEqual({ true, false })
		expect(Probe.shows(offer.instance, "You both get a Second Chance")).toBe(true)
		for _ = 1, Config.ShowSeconds * 2 do
			ClientHarness.advance(harness, 0.5)
		end
		expect({ isShown(offer), isShown(goal) }).toEqual({ false, true })
	end)

	it("opens the window of Roblox with one press, and goes", function()
		reachOffer()
		Probe.handlers(watch, offer.instance, "InviteOfferButton").activate(nil)
		expect(harness.invites.opened).toBe(1)
		expect(isShown(offer)).toBe(false)
	end)

	it("goes as soon as the player picks a beast up", function()
		reachOffer()
		ShopSteps.carry(harness, 1)
		ClientHarness.advance(harness, 0.5)
		expect(isShown(offer)).toBe(false)
	end)
end)
