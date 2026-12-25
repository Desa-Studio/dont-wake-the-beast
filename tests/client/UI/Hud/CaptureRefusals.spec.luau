--!strict
-- Tests for what Capture says besides its button: every press it cannot serve gets an answer, of the
-- beast that was pressed, and the ring around the button fills over the hold.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local FULL = "No room left! Take them home first."

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle
-- What the player was told.
local told: { string }

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	told = {}
	jest.spyOn(require(UI.Primitives.Toast), "show").mockImplementation(function(text: string)
		table.insert(told, text)
	end)
	screen = require(UI.Hud.CaptureButton).build(stage, ctx)
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- A sleeping beast of `species` in reach, `studs` away.
local function sleeper(species: string, studs: number): Model
	local model = ClientHarness.beast(harness, "Sleeping", Vector3.new(studs, 0, 0))
	model:SetAttribute("Species", species)
	ClientHarness.check(harness)
	return model
end

describe("Capture refusals", function()
	it("says somebody else got a sleeping beast first", function()
		sleeper("meadow_common", 3)
		harness.answers.CaptureStart = function()
			return { ok = false, code = "not_available" }
		end

		ctx.Carry.beginCapture()

		expect(told).toEqual({ "Someone else caught it!" })
	end)

	it("says nothing to a player whose character died meanwhile", function()
		sleeper("meadow_common", 3)
		harness.answers.CaptureStart = function()
			harness.ownPosition = nil
			return { ok = false, code = "not_available" }
		end

		ctx.Carry.beginCapture()

		expect(told).toEqual({})
	end)

	it("says the beast vanished when nobody has it", function()
		local model = sleeper("meadow_common", 3)
		harness.answers.CaptureStart = function()
			model:SetAttribute("State", "Gone")
			return { ok = false, code = "not_available" }
		end

		ctx.Carry.beginCapture()

		expect(told).toEqual({ "It vanished!" })
	end)
end)

describe("Capture refusals of a beast the player already has", function()
	-- Presses on a beast that `take` puts in somebody's arms before the refusal arrives.
	local function press(take: (model: Model) -> ())
		local model = sleeper("meadow_common", 3)
		harness.answers.CaptureStart = function()
			take(model)
			return { ok = false, code = "not_available" }
		end
		ctx.Carry.beginCapture()
	end

	it("says nothing when the cargo already holds it", function()
		press(function(model)
			ClientHarness.setCargo(harness, { model:GetAttribute("BeastId") :: string })
		end)

		expect(told).toEqual({})
	end)

	it("says nothing when the world already shows it in their arms", function()
		press(function(model)
			model:SetAttribute("State", "Carried")
			model:SetAttribute("Carrier", harness.userId)
		end)

		expect(told).toEqual({})
	end)

	it("says who has it when it is in the arms of another", function()
		press(function(model)
			model:SetAttribute("State", "Carried")
			model:SetAttribute("Carrier", harness.userId + 1)
		end)

		expect(told).toEqual({ "Someone else caught it!" })
	end)
end)

describe("Capture refusals of what the server counts another way", function()
	it("answers a press the server measured another way", function()
		sleeper("meadow_common", 3)
		harness.answers.CaptureStart = function()
			return { ok = false, code = "too_far" }
		end

		ctx.Carry.beginCapture()

		expect(told).toEqual({ "Get closer to it!" })
	end)

	it("answers a whole hold the server did not count", function()
		sleeper("meadow_common", 3)
		local code = "no_capture"
		harness.answers.CaptureFinish = function()
			return { ok = false, code = code }
		end
		ctx.Carry.beginCapture()
		ClientHarness.advance(harness, TripConfig.CaptureHoldSeconds)
		expect(told).toEqual({ "Almost! Hold it again." })

		code = "too_soon"
		ctx.Carry.beginCapture()
		ClientHarness.advance(harness, TripConfig.CaptureHoldSeconds)
		ClientHarness.advance(harness, TripConfig.CaptureRetrySeconds)
		expect(told).toEqual({ "Almost! Hold it again.", "Hold it a little longer!" })
	end)
end)

describe("Capture refusals besides the server's", function()
	it("answers a press with the arms full, and with the cart full", function()
		sleeper("meadow_common", 3)
		ClientHarness.setCargo(harness, { "beast-1" })
		ctx.Carry.beginCapture()
		expect(told).toEqual({ FULL })

		Steps.push(harness, Steps.trip(6))
		ClientHarness.setCargo(harness, { "b1", "b2", "b3", "b4", "b5", "b6" })
		ctx.Carry.beginCapture()

		expect(told).toEqual({ FULL, FULL })
		expect(ClientHarness.sentNames(harness)).toEqual({})
	end)

	it("names the biome of the beast that was pressed, not of the nearest one", function()
		sleeper("swamp_common", 4)
		harness.answers.CaptureStart = function()
			-- Another beast gets nearer while the answer is on its way.
			local nearer = ClientHarness.beast(harness, "Sleeping", Vector3.new(1, 0, 0))
			nearer:SetAttribute("Species", "canyon_common")
			return { ok = false, code = "locked" }
		end

		ctx.Carry.beginCapture()

		expect(told).toEqual({ "Unlock Swamp first!" })
	end)
end)

describe("Capture let go too soon", function()
	it("tells who only tapped it to hold it", function()
		sleeper("meadow_common", 3)
		ctx.Input.ActionBegan:Fire("Capture")
		ClientHarness.advance(harness, 0.1)
		ctx.Input.ActionEnded:Fire("Capture")

		expect(told).toEqual({ "Hold it a little longer!" })
		expect(ctx.Carry.isCapturing()).toBe(false)
	end)

	it("tells who walked away in the middle to get closer", function()
		sleeper("meadow_common", 3)
		ctx.Input.ActionBegan:Fire("Capture")
		ClientHarness.advance(harness, 0.5)
		harness.ownPosition = harness.here + Vector3.new(50, 0, 0)
		ClientHarness.check(harness)
		ctx.Input.ActionEnded:Fire("Capture")

		expect(told).toEqual({ "Get closer to it!" })
	end)
end)

describe("Capture let go of what is not theirs to take", function()
	it("tells who held a beast that another one took who has it, not to get closer", function()
		local model = sleeper("meadow_common", 3)
		ctx.Input.ActionBegan:Fire("Capture")
		ClientHarness.advance(harness, 0.5)
		model:SetAttribute("State", "Carried")
		model:SetAttribute("Carrier", harness.userId + 1)
		ClientHarness.check(harness)

		expect(told).toEqual({ "Someone else caught it!" })
	end)

	it("tells who tapped a beast of a closed biome what to unlock", function()
		sleeper("swamp_common", 3)
		ctx.Input.ActionBegan:Fire("Capture")
		ctx.Input.ActionEnded:Fire("Capture")

		expect(told).toEqual({ "Unlock Swamp first!" })
	end)

	it("says nothing to who held it to the end, nor to who pressed by no beast", function()
		ctx.Input.ActionBegan:Fire("Capture")
		ctx.Input.ActionEnded:Fire("Capture")
		sleeper("meadow_common", 3)
		ctx.Input.ActionBegan:Fire("Capture")
		ClientHarness.advance(harness, TripConfig.CaptureHoldSeconds)
		ctx.Input.ActionEnded:Fire("Capture")

		expect(told).toEqual({})
	end)
end)

describe("Capture ring", function()
	it("fills around the button over the hold and goes away with it", function()
		sleeper("meadow_common", 3)
		local ring = screen.instance:FindFirstChild("CaptureRing", true)
		assert(ring and ring:IsA("GuiObject") and ring.Parent, "expected the ring")
		local button = ring.Parent :: GuiObject
		local gradient = ring:FindFirstChildWhichIsA("UIGradient", true)
		assert(gradient, "expected what fills the ring")
		expect(button:IsA("GuiButton")).toBe(true)
		expect(ring.Visible).toBe(false)

		ctx.Carry.beginCapture()
		ClientHarness.advance(harness, TripConfig.CaptureHoldSeconds / 4)
		expect(ring.Visible).toBe(true)
		expect(ring.AbsoluteSize.X).toBeGreaterThan(button.AbsoluteSize.X)
		local early = gradient.Offset.X
		ClientHarness.advance(harness, TripConfig.CaptureHoldSeconds / 2)
		expect(gradient.Offset.X).toBeGreaterThan(early)

		ctx.Carry.endCapture()
		expect(ring.Visible).toBe(false)
	end)
end)
