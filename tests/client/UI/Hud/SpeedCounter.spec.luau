--!strict
-- Tests for SpeedCounter: the HUD counter of the player's Speed, live while they train.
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

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	screen = require(UI.Hud.SpeedCounter).build(stage, ctx)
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

-- The number the counter shows, as written.
local function shown(): string
	local amount = screen.instance:FindFirstChild("Amount", true)
	local text = amount and amount:FindFirstChild("Text", true)
	assert(text and text:IsA("TextLabel"), "expected the text of the Amount")
	return text.Text
end

describe("SpeedCounter", function()
	it("shows the Speed with the Speed icon under the coins", function()
		pushState({ speed = 12500 })

		expect(shown()).toBe("12,500")
		local image = screen.instance:FindFirstChild("Image", true)
		local tile = screen.instance:FindFirstChild("SpeedIcon", true)
		expect(tile).never.toBeNil()
		local Assets = require(UI.Assets)
		if image and image:IsA("ImageLabel") then
			expect(image.Image).toBe(Assets.Icons.Speed)
			-- The picture has its own colors.
			expect(image.ImageColor3).toBe(Color3.new(1, 1, 1))
		end
		local counter = require(UI.Theme).Hud.Counter
		local root = screen.instance :: Frame
		expect(root.Position.Y.Offset).toBeGreaterThanOrEqual(counter.Top + counter.Size.Y)
	end)
end)

describe("SpeedCounter while training", function()
	it("shortens the fastest training there is, which has no room for every digit", function()
		-- Ten hours at x256 with VIP, the drink and ten rebirths.
		pushState({
			speed = 6082560000,
			training = { speed = 6082560000, at = 1000, rate = 84480, boostedUntil = 2000 },
		})
		ClientHarness.advance(harness, 1)

		expect(shown()).toBe("6B")
	end)

	it("keeps a number that moves with every frame in its place", function()
		pushState({
			speed = 608256000000,
			training = { speed = 608256000000, at = 1000, rate = 84480, boostedUntil = 2000 },
		})
		-- Longer than the pop of what it said before.
		Stage.playOut(0.5)
		ClientHarness.advance(harness, 1)

		local place = screen.instance:FindFirstChild("Amount", true)
		local text = place and place:FindFirstChild("Text", true)
		assert(place and place:IsA("GuiObject"), "expected the place of the Amount")
		assert(text and text:IsA("GuiObject"), "expected the text of the Amount")
		expect(text.AbsoluteSize.X).toBeLessThanOrEqual(place.AbsoluteSize.X + 0.5)
	end)

	it("shows the live Speed while training and stops following frames after", function()
		local idle = #harness.frame:GetConnections()

		pushState({ speed = 100, training = { speed = 100, at = 1000, rate = 5, boostedUntil = 0 } })
		local training = #harness.frame:GetConnections()
		ClientHarness.advance(harness, 2)
		local live = shown()

		pushState({ speed = 110 }, { "training" })
		ClientHarness.advance(harness, 2)

		expect(training).toBe(idle + 1)
		expect(live).toBe("110")
		expect(#harness.frame:GetConnections()).toBe(idle)
		expect(shown()).toBe("110")
	end)
end)
