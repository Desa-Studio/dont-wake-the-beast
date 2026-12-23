--!strict
-- Tests for TutorialHint where the player got lost: on the treadmill it counts the Speed that is left
-- and then says how to get off, and it asks for no button the chat took away.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TutorialRules = require(ReplicatedStorage.Shared.Rules.TutorialRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local PHONE, PC = Vector2.new(832, 395), Vector2.new(1627, 866)

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.preferredInput = Enum.PreferredInput.Touch
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	screen = require(UI.Hud.TutorialHint).build(stage, ctx)
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- Sends the step `goal` to a player who trains from `speed`, 5 more each second.
local function train(goal: string, speed: number)
	local now = harness.clock:now()
	local training = { speed = speed, at = now, rate = 5, boostedUntil = 0 }
	local tutorial = { step = 4, goal = goal }
	Steps.push(harness, { speed = speed, training = training, tutorial = tutorial })
end

-- How tall the letters of the hint are drawn.
local function letters(root: Frame): number
	local text = root:FindFirstChild("Text", true)
	assert(text and text:IsA("TextLabel"), "expected the text")
	return text.TextBounds.Y
end

-- The hint on a layer of `size`.
local function mountOn(size: Vector2): Frame
	screen.destroy()
	local layer = Instance.new("Frame")
	layer.Size = UDim2.fromOffset(size.X, size.Y)
	layer.Parent = stage
	task.wait()
	screen = require(UI.Hud.TutorialHint).build(layer, ctx)
	return screen.instance :: Frame
end

describe("TutorialHint on the treadmill", function()
	it("counts the Speed that is left as it grows", function()
		local most = TutorialRules.trainSpeed()
		train("train", most - 100)
		expect(Probe.shows(screen.instance, "Keep running! 100 Speed to go!")).toBe(true)

		ClientHarness.advance(harness, 4)
		expect(Probe.shows(screen.instance, "Keep running! 80 Speed to go!")).toBe(true)
	end)

	it("says to stop once the step is done, and the next goal once off it", function()
		train("rare", 160)
		expect(Probe.shows(screen.instance, "Fast enough! Press Stop to hop off!")).toBe(true)

		local listener = assert(harness.stateListener, "expected ClientState to be listening")
		listener({ values = {}, cleared = { "training" } })

		expect(Probe.shows(screen.instance, "You're faster now! Go get a Snorehorn!")).toBe(true)
	end)

	it("tells a new player who hops on it what to do, not that they are fast", function()
		train("capture", 0)
		expect(Probe.shows(screen.instance, "Hold Capture next to the sleeping beast!")).toBe(true)

		train("collect", 20)
		expect(Probe.shows(screen.instance, "Step on the plate to grab your coins!")).toBe(true)
	end)
end)

describe("TutorialHint and the chat", function()
	it("asks to close the chat while it hides the button of the upgrades", function()
		local layer = Instance.new("Frame")
		layer.Size = UDim2.fromOffset(PHONE.X, PHONE.Y)
		layer.Parent = stage
		local Trove = require(ReplicatedStorage.Packages.Trove)
		local trove = Trove.new()
		require(UI.Hud.ChatRoom).follow(layer, ctx, trove)
		Steps.push(harness, { tutorial = { step = 6, goal = "upgrade" } })

		harness.chatOpen = true
		ClientHarness.advance(harness, 1)
		ClientHarness.advance(harness, 1)
		expect(Probe.shows(screen.instance, "Close the chat, then open Upgrades!")).toBe(true)

		harness.chatOpen = false
		ClientHarness.advance(harness, 1)
		ClientHarness.advance(harness, 1)
		expect(Probe.shows(screen.instance, "Open Upgrades and buy one!")).toBe(true)
		trove:Destroy()
	end)
end)

describe("TutorialHint on a PC", function()
	it("is larger there than on a phone", function()
		Steps.push(harness, { tutorial = { step = 1, goal = "collect" } })
		local phone = mountOn(PHONE)
		Stage.rest(phone)
		local small = letters(phone)
		local pc = mountOn(PC)
		Stage.rest(pc)

		expect(letters(pc)).toBeGreaterThan(small * 1.2)
	end)
end)
