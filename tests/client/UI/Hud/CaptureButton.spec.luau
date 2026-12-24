--!strict
-- Tests for CaptureButton: the HUD button that captures, shown only when there is something to
-- capture, with a bar that fills over the hold.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local HOLD = TripConfig.CaptureHoldSeconds
local PLACE = require(StarterPlayer.StarterPlayerScripts.Client.UI.Theme).Sizes.CaptureButton

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle
local CaptureButton: typeof(require(StarterPlayer.StarterPlayerScripts.Client.UI.Hud.CaptureButton))
local toasts: { read destroy: () -> () }

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	CaptureButton = require(StarterPlayer.StarterPlayerScripts.Client.UI.Hud.CaptureButton)
	-- The same Toast module CaptureButton speaks through, after the reset of the modules.
	toasts = require(StarterPlayer.StarterPlayerScripts.Client.UI.Primitives.Toast).new(stage, {})
	screen = CaptureButton.build(stage, ctx)
end)

afterEach(function()
	screen.destroy()
	toasts.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function root(): GuiObject
	local instance = screen.instance
	assert(instance:IsA("GuiObject"), "expected the screen to be a GuiObject")
	return instance
end

local function fillOf(): number
	local bar = root():FindFirstChild("ProgressBar")
	local fill = bar and bar:FindFirstChild("Fill")
	assert(fill and fill:IsA("Frame"), "expected the fill of the bar")
	return fill.Size.X.Scale
end

local function beastInReach()
	ClientHarness.beast(harness, "Sleeping", Vector3.new(3, 0, 0))
	ClientHarness.check(harness)
end

describe("CaptureButton visibility", function()
	it("shows only while a beast is in reach and an arm is free", function()
		expect(root().Visible).toBe(false)

		beastInReach()
		expect(root().Visible).toBe(true)

		ClientHarness.setCargo(harness, { "beast-1" })
		expect(root().Visible).toBe(false)
	end)
end)

describe("CaptureButton hold", function()
	it("fills its bar over the hold and empties it when the capture ends", function()
		beastInReach()

		ctx.Carry.beginCapture()
		ClientHarness.advance(harness, HOLD / 2)
		expect(fillOf()).toBeCloseTo(0.5)

		ctx.Carry.endCapture()
		expect(fillOf()).toBe(0)
	end)

	it("hands its button to the Capture action, so touch goes the way of E and ButtonX", function()
		local button = root():FindFirstChildWhichIsA("GuiButton", true)
		local action = harness.inputOwner:FindFirstChild("Capture", true)
		assert(button and action, "expected the button and the Capture action")

		-- Input binds a button once it is in the game: here, a resumption point after the build
		-- placed it on the stage.
		local bound = Stage.waitFor(function()
			for _, child in action:GetChildren() do
				if child:IsA("InputBinding") and child.UIButton == button then
					return true
				end
			end
			return false
		end)
		expect(bound).toBe(true)
	end)
end)

describe("CaptureButton under a finger", function()
	it("lets go of the Capture action when it hides, so a hidden button cannot hold it", function()
		beastInReach()
		local ended = 0
		ctx.Input.ActionEnded:Connect(function(action: ClientContext.GameAction)
			ended += if action == "Capture" then 1 else 0
		end)
		local action = harness.inputOwner:FindFirstChild("Capture", true)
		assert(action, "expected the Capture action")
		local finger = Instance.new("InputBinding")
		finger.Type = Enum.InputBindingType.Scriptable
		finger.Parent = action
		finger:Fire(true)
		task.wait()

		harness.ownPosition = harness.here + Vector3.new(40, 0, 0)
		ClientHarness.check(harness)

		expect(root().Visible).toBe(false)
		expect(Stage.waitFor(function()
			return ended > 0
		end)).toBe(true)
		finger:Destroy()
	end)
end)

describe("CaptureButton placement", function()
	it("keeps to the margin when the player does not play by touch", function()
		expect(CaptureButton.clearance(Enum.PreferredInput.KeyboardAndMouse, nil)).toBe(
			PLACE.Margin
		)
		expect(CaptureButton.clearance(Enum.PreferredInput.Gamepad, nil)).toBe(PLACE.Margin)
	end)

	it("sits above Roblox's jump button on touch, measured from it", function()
		-- The jump button's top is 160 real px above the bottom of a layer scaled to 0.8.
		local jump = { top = 178, layerBottom = 338, scale = 0.8 }

		local clearance = CaptureButton.clearance(Enum.PreferredInput.Touch, jump)

		expect(clearance).toBe(160 / 0.8 + PLACE.Gap)
	end)

	it("falls back to the Theme clearance on touch when there is no jump button", function()
		expect(CaptureButton.clearance(Enum.PreferredInput.Touch, nil)).toBe(PLACE.TouchClearance)
	end)
end)

-- Whether a toast on the stage shows `text`.
local function toasted(text: string): boolean
	for _, label in stage:GetDescendants() do
		if label:IsA("TextLabel") and label.Text == text then
			return true
		end
	end
	return false
end

-- A beast in `state` in reach, whose CaptureStart the fake server refuses with `code`.
local function refusedAtStart(state: string, code: string)
	ClientHarness.beast(harness, state, Vector3.new(3, 0, 0))
	ClientHarness.check(harness)
	harness.answers.CaptureStart = function()
		return { ok = false, code = code }
	end
end

describe("CaptureButton refusals", function()
	it("shows Someone else caught it! when the race for a loose beast is lost", function()
		refusedAtStart("Loose", "not_available")

		ctx.Carry.beginCapture()

		expect(toasted("Someone else caught it!")).toBe(true)
	end)

	it("shows It got away from you! for lost_it", function()
		refusedAtStart("Loose", "lost_it")

		ctx.Carry.beginCapture()

		expect(toasted("It got away from you!")).toBe(true)
	end)
end)

describe("CaptureButton with a beast nobody else has", function()
	it("shows It vanished! when the beast disappears during the hold", function()
		local model = ClientHarness.beast(harness, "Sleeping", Vector3.new(3, 0, 0))
		ClientHarness.check(harness)
		ctx.Carry.beginCapture()

		-- The Legendary that waits vanishes when the next one comes: its model leaves the world.
		model:Destroy()
		ClientHarness.check(harness)

		expect(toasted("It vanished!")).toBe(true)
		expect(toasted("Someone else caught it!")).toBe(false)
	end)

	it("says nothing when the player walks away from a beast that is still there", function()
		beastInReach()
		ctx.Carry.beginCapture()

		harness.ownPosition = harness.here + Vector3.new(40, 0, 0)
		ClientHarness.check(harness)

		expect(toasted("It vanished!")).toBe(false)
	end)
end)

-- What the button reads, and whether its padlock shows.
local function face(): { text: string, padlock: boolean }
	local button = root():FindFirstChildWhichIsA("GuiButton", true)
	local text = button and button:FindFirstChild("Text", true)
	local padlock = root():FindFirstChild("LockBadge", true)
	assert(text and text:IsA("TextLabel"), "expected the label of the button")
	assert(padlock and padlock:IsA("GuiObject"), "expected the padlock of the button")
	return { text = text.Text, padlock = padlock.Visible }
end

-- A beast of Swamp in `state` at `offset`, seen by the controllers.
local function swampBeast(state: string, offset: Vector3)
	ClientHarness.beast(harness, state, offset):SetAttribute("Species", "swamp_common")
	ClientHarness.check(harness)
end

local LOCKED = { text = "Locked", padlock = true }
local FREE = { text = "Capture", padlock = false }

describe("CaptureButton and a beast of a closed biome", function()
	it("shows it is locked before the press, asleep or loose, until the biome opens", function()
		swampBeast("Sleeping", Vector3.new(4, 0, 0))
		local asleep = face()
		swampBeast("Loose", Vector3.new(3, 0, 0))
		local loose = face()

		local listener = assert(harness.stateListener, "expected ClientState to be listening")
		listener({ values = { biomes = { "Meadow", "Swamp" } }, cleared = {} })

		expect(asleep).toEqual(LOCKED)
		expect(loose).toEqual(LOCKED)
		expect(face()).toEqual(FREE)
	end)

	it("is free for a beast of a closed biome that wandered into an open one", function()
		ClientHarness.beast(harness, "Sleeping", Vector3.new(2, 0, 0))
			:SetAttribute("Stray", "Meadow")
		for _, model in harness.serverRoot:GetChildren() do
			model:SetAttribute("Species", "swamp_common")
		end
		ClientHarness.check(harness)
		expect(face()).toEqual(FREE)
	end)

	it("follows the nearest beast from an open biome to a closed one", function()
		beastInReach()
		local open = face()

		swampBeast("Sleeping", Vector3.new(1, 0, 0))

		expect(open).toEqual(FREE)
		expect(face()).toEqual(LOCKED)
	end)

	it("names the biome to unlock when the player presses it all the same", function()
		harness.answers.CaptureStart = function()
			return { ok = false, code = "locked" }
		end
		swampBeast("Loose", Vector3.new(3, 0, 0))

		ctx.Carry.beginCapture()

		expect(toasted("Unlock Swamp first!")).toBe(true)
	end)
end)

describe("CaptureButton and a beast on guard", function()
	it("says it was for running, for noticed", function()
		beastInReach()
		harness.answers.CaptureFinish = function()
			return { ok = false, code = "noticed" }
		end

		ctx.Carry.beginCapture()
		ClientHarness.advance(harness, HOLD)

		expect(toasted("It heard you! Walk, don't run.")).toBe(true)
	end)
end)

describe("CaptureButton after a capture", function()
	it("does not flicker after a capture", function()
		beastInReach()
		local changes: { boolean } = {}
		ctx.Carry.CapturableChanged:Connect(function(can: boolean)
			table.insert(changes, can)
		end)

		ctx.Carry.beginCapture()
		ClientHarness.advance(harness, HOLD)
		ClientHarness.check(harness)

		expect(root().Visible).toBe(false)
		expect(changes).toEqual({ false })
	end)
end)
