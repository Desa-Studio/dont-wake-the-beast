--!strict
-- Tests for TrainBubble (spec 009, line E): the bubble that floats beside the runner every now and then, and
-- gives a little Speed to whoever pops it with a finger, the mouse, a key or a gamepad.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local BubbleRules = require(ReplicatedStorage.Shared.Rules.BubbleRules)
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
local BUBBLES = Treadmill.Bubbles
local RATE = 20
local BUTTON = "BubbleButton"

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle
local root: Frame
local watch: Probe.Watch

beforeEach(function()
	jest.resetModules()
	watch = Probe.watch()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	screen = require(UI.Hud.TrainBubble).build(stage, ctx)
	root = screen.instance :: Frame
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- Has the player get on the treadmill now.
local function train()
	local now = harness.clock:now()
	local training = { speed = 0, at = now, rate = RATE, boostedUntil = 0 }
	ShopSteps.pushRaw(harness, { training = training, bubblesFrom = now })
end

-- Trains until the first bubble has been out for a while.
local function trainToBubble()
	train()
	ClientHarness.advance(harness, BUBBLES.Every + 1)
end

-- Whether there is a bubble to pop.
local function isOut(): boolean
	local button = root:FindFirstChild(BUTTON, true)
	assert(button and button:IsA("GuiObject"), "expected the bubble")
	return root.Visible and button.Visible
end

local function press()
	Probe.handlers(watch, root, BUTTON).activate(Enum.UserInputType.Touch)
end

-- The bubbles asked for, in order.
local function popped(): { unknown }
	local bubbles = {}
	for _, sent in harness.sent do
		if sent.name == "PopBubble" then
			-- Reason: what the harness keeps of a request is not typed.
			table.insert(bubbles, (sent.args :: any).bubble)
		end
	end
	return bubbles
end

-- What bubble `number` says it gives.
local function gainOf(number: number): string
	local training = { speed = 0, at = 0, rate = RATE, boostedUntil = 0 }
	return `+{BubbleRules.gain(training, 0, number)}`
end

local GAIN = gainOf(1)
local GOLDEN = BUBBLES.GoldenEvery

describe("TrainBubble", function()
	it("comes out while the player trains, says what it gives, and goes on its own", function()
		train()
		ClientHarness.advance(harness, BUBBLES.Every - 1)
		expect(isOut()).toBe(false)
		ClientHarness.advance(harness, 2)
		expect(isOut()).toBe(true)
		expect(Probe.shows(root, GAIN)).toBe(true)
		ClientHarness.advance(harness, BUBBLES.Seconds)
		expect(isOut()).toBe(false)
		expect(popped()).toEqual({})
	end)

	it("pops once at a touch, says so for a moment, and the next one comes out", function()
		trainToBubble()
		press()
		press()
		expect(isOut()).toBe(false)
		expect(Probe.shows(root, GAIN)).toBe(true)
		ClientHarness.advance(harness, 1.5)
		expect(root.Visible).toBe(false)
		ClientHarness.advance(harness, BUBBLES.Every - 1.5)
		expect(isOut()).toBe(true)
		press()
		expect(popped()).toEqual({ 1, 2 })
	end)
end)

describe("TrainBubble as the training goes on", function()
	it("says twice as much as soon as an Energy Drink runs", function()
		trainToBubble()
		local now = harness.clock:now()
		local training = { speed = 0, at = now, rate = RATE, boostedUntil = now + 300 }
		ShopSteps.pushRaw(harness, { training = training })
		ClientHarness.advance(harness, 0.1)
		expect(Probe.shows(root, GAIN)).toBe(false)
		expect(Probe.shows(root, `+{BubbleRules.gain(training, now, 1)}`)).toBe(true)
	end)

	it("comes out at one side and then at the other, off the runner", function()
		trainToBubble()
		local first = root.Position.X.Offset
		ClientHarness.advance(harness, BUBBLES.Every)
		expect(first).toBeGreaterThan(100)
		expect(root.Position.X.Offset).toBeLessThan(-100)
	end)

	it("counts again for who gets off and on", function()
		trainToBubble()
		press()
		ShopSteps.pushRaw(harness, {}, { "training", "bubblesFrom" })
		ClientHarness.advance(harness, 2)
		expect(isOut()).toBe(false)
		trainToBubble()
		press()
		expect(popped()).toEqual({ 1, 1 })
	end)
end)

describe("TrainBubble when it is golden", function()
	-- Trains until bubble `number` has been out for a while.
	local function trainTo(number: number)
		train()
		ClientHarness.advance(harness, number * BUBBLES.Every + 1)
	end

	local function glass(): (Color3, number)
		local face = root:FindFirstChild("Glass", true)
		assert(face and face:IsA("Frame"), "expected the glass")
		local paint = assert(face:FindFirstChildOfClass("UIGradient"), "expected its colors")
		local scale = assert(face:FindFirstChildOfClass("UIScale"), "expected its scale")
		return paint.Color.Keypoints[1].Value, scale.Scale
	end

	it("comes one of every few, larger, in gold, and gives more", function()
		trainTo(GOLDEN - 1)
		local plain, size = glass()
		expect(Probe.shows(root, GAIN)).toBe(true)
		ClientHarness.advance(harness, BUBBLES.Every)
		local gold, larger = glass()
		expect(gold).never.toEqual(plain)
		expect(larger).toBeGreaterThan(size * 1.1)
		expect(Probe.shows(root, gainOf(GOLDEN))).toBe(true)

		ClientHarness.advance(harness, BUBBLES.Every)
		expect((glass())).toEqual(plain)
		expect(Probe.shows(root, GAIN)).toBe(true)
	end)

	it("throws papers over the runner when it pops, and a plain one does not", function()
		local cheer = jest.spyOn(ctx.Effects, "cheer")
		trainTo(GOLDEN - 1)
		press()
		expect(cheer).never.toHaveBeenCalled()
		ClientHarness.advance(harness, BUBBLES.Every)
		press()
		expect(cheer).toHaveBeenCalledTimes(1)
		expect(popped()).toEqual({ GOLDEN - 1, GOLDEN })
	end)
end)

describe("TrainBubble for who never popped one", function()
	local function says(): boolean
		return Probe.shows(root, "Tap!")
	end

	it("says to tap it until the first one bursts", function()
		trainToBubble()
		expect(says()).toBe(false)
		ShopSteps.pushRaw(harness, { bubbleTip = true })
		ClientHarness.advance(harness, 0.1)
		expect(says()).toBe(true)
		-- Whoever let the first one go is who needs it.
		ClientHarness.advance(harness, BUBBLES.Every)
		expect(says()).toBe(true)

		press()
		expect(says()).toBe(false)
		-- Before the server has answered.
		ClientHarness.advance(harness, BUBBLES.Every)
		expect(isOut()).toBe(true)
		expect(says()).toBe(false)
	end)

	it("says it again the next time for who the server never heard", function()
		ShopSteps.pushRaw(harness, { bubbleTip = true })
		trainToBubble()
		press()
		-- The answer was a no: the server still asks for the word.
		ShopSteps.pushRaw(harness, {}, { "training", "bubblesFrom" })
		ClientHarness.advance(harness, 2)
		trainToBubble()
		expect(says()).toBe(true)
	end)
end)

describe("TrainBubble without a finger", function()
	it("pops with the key that saves a beast, which has none to save there", function()
		ctx.Input.ActionBegan:Fire("SaveBeast")
		trainToBubble()
		ctx.Input.ActionBegan:Fire("Capture")
		ctx.Input.ActionBegan:Fire("SaveBeast")
		expect(popped()).toEqual({ 1 })
		expect(root:FindFirstChild("KeyHint", true)).never.toBeNil()
	end)

	it("leaves the key and the place to the offer of a Second Chance", function()
		trainToBubble()
		local offer = Instance.new("Frame")
		offer.Name = require(UI.Hud.HudLayout).offer
		offer.Parent = stage
		ctx.Input.ActionBegan:Fire("SaveBeast")
		ClientHarness.advance(harness, 0.1)
		expect(isOut()).toBe(false)
		expect(popped()).toEqual({})
	end)
end)

describe("TrainBubble and the rest of the screen", function()
	it("leaves the tutorial and the windows alone", function()
		ShopSteps.pushRaw(harness, { tutorial = { step = 4, goal = "train" } })
		trainToBubble()
		expect(isOut()).toBe(false)
		ShopSteps.pushRaw(harness, {}, { "tutorial" })
		ClientHarness.advance(harness, 0.1)
		expect(isOut()).toBe(true)
		ctx.PanelControls.open("Shop")
		ClientHarness.advance(harness, 0.1)
		expect(isOut()).toBe(false)
		ctx.Input.ActionBegan:Fire("SaveBeast")
		expect(popped()).toEqual({})
	end)
end)

describe("TrainBubble for who wants less", function()
	it("floats up, and stays still for who asked Roblox for less motion", function()
		trainToBubble()
		local before = root.Position.Y.Scale
		ClientHarness.advance(harness, 1)
		expect(root.Position.Y.Scale).toBeLessThan(before)

		jest.spyOn(require(ReplicatedStorage.Shared.Infra.CameraShot), "isStill")
			.mockReturnValue(true)
		ClientHarness.advance(harness, 0.1)
		local still = root.Position
		ClientHarness.advance(harness, 1)
		expect(root.Position).toEqual(still)
	end)

	it("bursts in a ring that opens and goes, but for who asked for less motion", function()
		local function ringShows(): boolean
			local ring = root:FindFirstChild("Ring")
			assert(ring and ring:IsA("GuiObject"), "expected the ring")
			return ring.Visible
		end
		trainToBubble()
		expect(ringShows()).toBe(false)
		press()
		expect(ringShows()).toBe(true)
		ClientHarness.advance(harness, 0.5)
		expect(ringShows()).toBe(false)

		jest.spyOn(require(ReplicatedStorage.Shared.Infra.CameraShot), "isStill")
			.mockReturnValue(true)
		ClientHarness.advance(harness, BUBBLES.Every)
		press()
		expect(ringShows()).toBe(false)
	end)
end)

describe("TrainBubble and the effects", function()
	it("throws its sparks only with all the effects", function()
		local function sparks(): boolean
			trainToBubble()
			press()
			local burst = root:FindFirstChild("Burst", true)
			assert(burst and burst:IsA("GuiObject"), "expected the sparks")
			return burst.Visible
		end
		local detail = "Low"
		jest.spyOn(ctx.SettingsControls, "detail").mockImplementation(function()
			return detail
		end)
		expect(sparks()).toBe(false)
		detail = "High"
		expect(sparks()).toBe(true)
	end)
end)

describe("TrainBubble and what waits off the treadmill", function()
	it("does not come out for who has a trip to do, whom nothing tells to go on", function()
		trainToBubble()
		expect(isOut()).toBe(true)
		-- The next goal is to bring home an Epic.
		ShopSteps.pushRaw(harness, { goals = ShopSteps.before("upgrades3") })
		ClientHarness.advance(harness, 0)
		expect(isOut()).toBe(false)

		ShopSteps.pushRaw(harness, { rebirths = 1 })
		ClientHarness.advance(harness, 0)
		expect(isOut()).toBe(true)
	end)
end)
