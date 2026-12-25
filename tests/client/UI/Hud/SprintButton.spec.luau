--!strict
-- Tests for SprintButton: the HUD button that holds Sprint, blue at rest and orange while the
-- player sprints.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local THEMES = require(UI.Theme).ButtonThemes

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	screen = require(UI.Hud.SprintButton).build(stage, ctx)
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function button(): ImageButton
	local found = screen.instance:FindFirstChild("Button", true)
	assert(found and found:IsA("ImageButton"), "expected the Button of the screen")
	return found
end

-- The color of the button's outline, which is its theme's.
local function outline(): Color3
	local body = button():FindFirstChild("Body")
	assert(body and body:IsA("Frame"), "expected the body of the button")
	return body.BackgroundColor3
end

describe("SprintButton for who has just come", function()
	it("does not show until the player is somewhere out of their plot", function()
		harness.ownPosition = nil
		ShopSteps.pushRaw(harness, { plot = 1 })
		expect((screen.instance :: Frame).Visible).toBe(false)

		harness.ownPosition = Vector3.new(0, 3, -200)
		ClientHarness.advance(harness, 0.3)
		expect((screen.instance :: Frame).Visible).toBe(true)
	end)

	it("does not show before the server says which plot is theirs", function()
		expect((screen.instance :: Frame).Visible).toBe(false)
	end)
end)

describe("SprintButton on the first trip of a player", function()
	it("comes with the second beast: running wakes the first up", function()
		ShopSteps.pushRaw(harness, { plot = 1, tutorial = { step = 1, goal = "capture" } })
		harness.ownPosition = Vector3.new(0, 3, -200)
		ClientHarness.advance(harness, 0.3)
		local root = screen.instance :: Frame
		expect(root.Visible).toBe(false)
		ShopSteps.pushRaw(harness, { tutorial = { step = 2, goal = "deliver" } })
		expect(root.Visible).toBe(false)

		ShopSteps.pushRaw(harness, { tutorial = { step = 3, goal = "collect" } })
		expect(root.Visible).toBe(true)
	end)
end)

describe("SprintButton for who has to run home", function()
	it("shows on the first trip too, with a beast in the arms and no Calm left", function()
		local bar = { id = "b1", species = "meadow_uncommon", value = 20, at = 1000, rate = 1 }
		local tutorial = { step = 2, goal = "deliver" }
		ShopSteps.pushRaw(
			harness,
			{ plot = 1, calmCharges = 1, trip = { bar }, tutorial = tutorial }
		)
		harness.ownPosition = Vector3.new(0, 3, -200)
		ClientHarness.advance(harness, 0.3)
		expect((screen.instance :: Frame).Visible).toBe(false)

		ShopSteps.pushRaw(harness, { calmCharges = 0 })
		expect((screen.instance :: Frame).Visible).toBe(true)
	end)
end)

describe("SprintButton", function()
	it("is bound to the Sprint action of Input", function()
		local action = harness.inputOwner:FindFirstChild("Sprint", true)
		assert(action, "expected the Sprint action")

		-- Input binds a button once it is in the game: a resumption point after the build.
		local bound = Stage.waitFor(function()
			for _, child in action:GetChildren() do
				if child:IsA("InputBinding") and child.UIButton == button() then
					return true
				end
			end
			return false
		end)
		expect(bound).toBe(true)
	end)

	it("turns orange while sprinting and back to blue after", function()
		expect(outline()).toEqual(THEMES.blue.Outline)

		ctx.Input.ActionBegan:Fire("Sprint")
		expect(outline()).toEqual(THEMES.orange.Outline)

		ctx.Input.ActionEnded:Fire("Sprint")
		expect(outline()).toEqual(THEMES.blue.Outline)
	end)
end)
