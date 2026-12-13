--!strict
-- Tests for SprintButton: the HUD button that holds Sprint, blue at rest and orange while the
-- player sprints.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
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
