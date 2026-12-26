--!strict
-- Tests for TreadmillPrompt: the Train and Stop button of the player's own treadmill (E14).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local TutorialRules = require(ReplicatedStorage.Shared.Rules.TutorialRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local OWN_PLOT = 1
local OTHER_PLOT = 2

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle
local watch: Probe.Watch

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	watch = Probe.watch()
	screen = require(UI.Hud.TreadmillPrompt).build(stage, ctx)
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function pushState(values: { [string]: unknown }, cleared: { string }?)
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	listener({ values = values, cleared = cleared or {} })
end

-- Puts the local character `dx` studs to the right of the center of the treadmill of `plot`.
local function standAt(plot: number, dx: number)
	local center = WorldLayout.plot(plot).treadmill
	harness.ownPosition = Vector3.new(center.x + dx, 3, center.z)
	ClientHarness.advance(harness, require(UI.Theme).Progress.CheckSeconds)
end

-- What the prompt offers: the text of its button, or nil while it is hidden.
local function offered(): string?
	local button = screen.instance:FindFirstChild("PromptButton", true)
	assert(button and button:IsA("GuiButton"), "expected the PromptButton")
	local root = screen.instance :: GuiObject
	if not (root.Visible and button.Visible) then
		return nil
	end
	return Probe.buttonText(screen.instance, "PromptButton")
end

describe("TreadmillPrompt", function()
	it("stays close to the bottom edge, off the character", function()
		pushState({ training = { speed = 0, at = 1000, rate = 5, boostedUntil = 0 } })
		for _, size in { Vector2.new(832, 395), Vector2.new(1050, 727), Vector2.new(1627, 866) } do
			local layer = Instance.new("Frame")
			layer.Size = UDim2.fromOffset(size.X, size.Y)
			layer.Parent = stage
			task.wait()
			screen.destroy()
			screen = require(UI.Hud.TreadmillPrompt).build(layer, ctx)
			Stage.still(layer)
			local root = screen.instance :: Frame
			-- The character is in the middle, and a phone shows it whole in the third under it.
			expect(root.AbsolutePosition.Y - layer.AbsolutePosition.Y).toBeGreaterThan(
				size.Y * 0.75
			)
		end
	end)

	it("offers Train on the own treadmill, Stop while training and nothing elsewhere", function()
		pushState({ plot = OWN_PLOT })
		local edge = WorldLayout.plot(OWN_PLOT).treadmillSize.x / 2 + Treadmill.MountReach

		standAt(OWN_PLOT, 0)
		local onIt = offered()
		standAt(OWN_PLOT, edge - 0.5)
		local atTheEdge = offered()
		standAt(OWN_PLOT, edge + 1)
		local beyond = offered()
		standAt(OTHER_PLOT, 0)
		local onAnother = offered()

		standAt(OWN_PLOT, 0)
		pushState({ training = { speed = 0, at = 1000, rate = 5, boostedUntil = 0 } })
		local training = offered()
		standAt(OTHER_PLOT, 0)
		local trainingAway = offered()

		expect(onIt).toBe("Train")
		expect(atTheEdge).toBe("Train")
		expect(beyond).toBeNil()
		expect(onAnother).toBeNil()
		expect(training).toBe("Stop")
		expect(trainingAway).toBe("Stop")
	end)
end)

describe("TreadmillPrompt with a beast or a press", function()
	it("offers nothing while the player carries a beast", function()
		pushState({ plot = OWN_PLOT })
		pushState({
			trip = {
				{ id = "beast-1", species = "meadow_common", value = 100, at = 1000, rate = 2 },
			},
		})

		standAt(OWN_PLOT, 0)

		expect(offered()).toBeNil()
	end)

	it("Train asks to mount and Stop asks to dismount", function()
		pushState({ plot = OWN_PLOT })
		standAt(OWN_PLOT, 0)
		Probe.handlers(watch, screen.instance, "PromptButton").activate(nil)

		pushState({ training = { speed = 0, at = 1000, rate = 5, boostedUntil = 0 } })
		Probe.handlers(watch, screen.instance, "PromptButton").activate(nil)

		expect(ClientHarness.sentNames(harness)).toEqual({ "TreadmillMount", "TreadmillDismount" })
	end)
end)

describe("TreadmillPrompt without a finger", function()
	it("trains and stops with the Capture key, which has nothing to capture there", function()
		pushState({ plot = OWN_PLOT })
		ctx.Input.ActionBegan:Fire("Capture")
		standAt(OWN_PLOT, 0)
		ctx.Input.ActionBegan:Fire("Capture")
		ctx.Input.ActionBegan:Fire("Calm")
		pushState({ training = { speed = 0, at = 1000, rate = 5, boostedUntil = 0 } })
		ctx.Input.ActionBegan:Fire("Capture")

		local mounts = {}
		for _, name in ClientHarness.sentNames(harness) do
			if string.find(name, "Treadmill") then
				table.insert(mounts, name)
			end
		end
		expect(mounts).toEqual({ "TreadmillMount", "TreadmillDismount" })
		expect(screen.instance:FindFirstChild("KeyHint", true)).never.toBeNil()
	end)

	it("leaves the key to a beast in reach and to an open panel", function()
		pushState({ plot = OWN_PLOT })
		standAt(OWN_PLOT, 0)
		ctx.PanelControls.open("Shop")
		ctx.Input.ActionBegan:Fire("Capture")
		ctx.PanelControls.close()
		jest.spyOn(ctx.Carry, "canCapture").mockImplementation(function()
			return true
		end)
		ctx.Input.ActionBegan:Fire("Capture")

		expect(table.find(ClientHarness.sentNames(harness), "TreadmillMount")).toBeNil()
	end)
end)

describe("TreadmillPrompt once the player is fast enough", function()
	-- Trains with `speed` at a step of the tutorial that asks for `goal`, or with it over when nil, and says
	-- whether the button calls for a press.
	local function calls(speed: number, goal: string?): boolean
		local training = { speed = speed, at = harness.clock:now(), rate = 0, boostedUntil = 0 }
		pushState(
			{ training = training, tutorial = if goal then { step = 4, goal = goal } else nil },
			if goal then nil else { "tutorial" }
		)
		ClientHarness.advance(harness, require(UI.Theme).Progress.CheckSeconds)
		expect(offered()).toBe("Stop")
		return require(UI.Motion).activeCount() > 0
	end

	it("has Stop pulse from the moment the tutorial lets go of them", function()
		local enough = TutorialRules.trainSpeed()

		expect(calls(enough - 1, "train")).toBe(false)
		-- The server says that the step is done a moment later than the counter.
		expect(calls(enough, "train")).toBe(false)
		expect(calls(enough, "rare")).toBe(true)

		pushState({}, { "training" })
		expect(require(UI.Motion).activeCount()).toBe(0)
	end)

	it("leaves it still for who has not trained enough and once the tutorial is over", function()
		local enough = TutorialRules.trainSpeed()

		expect(calls(enough - 1, "rare")).toBe(false)
		-- From then on it is Go get it! that calls.
		expect(calls(enough, nil)).toBe(false)
	end)
end)
