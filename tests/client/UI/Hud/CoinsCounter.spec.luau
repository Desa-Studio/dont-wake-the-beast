--!strict
-- Tests for CoinsCounter: the HUD counter of the player's coins, which counts up to a new balance.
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
local countSeconds: number

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	screen = require(UI.Hud.CoinsCounter).build(stage, ctx)
	countSeconds = require(UI.Theme).Panels.CountSeconds
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function pushState(values: { [string]: unknown })
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	listener({ values = values, cleared = {} })
end

-- The number the counter shows, as written.
local function shown(): string
	local amount = screen.instance:FindFirstChild("Amount", true)
	local text = amount and amount:FindFirstChild("Text", true)
	assert(text and text:IsA("TextLabel"), "expected the text of the Amount")
	return text.Text
end

describe("CoinsCounter", function()
	it("shows 3,500 with the coin icon", function()
		pushState({ coins = 3500 })
		ClientHarness.advance(harness, countSeconds)

		expect(shown()).toBe("3,500")
		local image = screen.instance:FindFirstChild("Image", true)
		assert(image and image:IsA("ImageLabel"), "expected the image of an icon")
		expect(image.Image).toBe(require(UI.Assets).Icons.Coin)
		-- The picture has its own colors.
		expect(image.ImageColor3).toBe(Color3.new(1, 1, 1))
		expect(image:FindFirstAncestor("CoinIcon")).never.toBeNil()
	end)

	it("is read over a sign of the world: a shade behind the number that fades out", function()
		local shade = screen.instance:FindFirstChild("Shade", true)
		assert(shade and shade:IsA("Frame"), "expected the shade behind the counter")
		local fade = shade:FindFirstChildOfClass("UIGradient")
		assert(fade, "expected the shade to fade")
		local points = fade.Transparency.Keypoints

		expect(points[1].Value).toBeLessThanOrEqual(0.5)
		expect(points[#points].Value).toBe(1)
	end)

	it("counts up to the new balance over 0.4 s", function()
		pushState({ coins = 1000 })

		ClientHarness.advance(harness, countSeconds / 2)
		local halfway = tonumber((string.gsub(shown(), ",", ""))) or -1
		expect(halfway).toBeGreaterThan(0)
		expect(halfway).toBeLessThan(1000)

		ClientHarness.advance(harness, countSeconds / 2)
		expect(shown()).toBe("1,000")
	end)

	it("follows frames only while it counts", function()
		local idle = #harness.frame:GetConnections()

		pushState({ coins = 1000 })
		local counting = #harness.frame:GetConnections()
		ClientHarness.advance(harness, countSeconds)

		expect(counting).toBe(idle + 1)
		expect(#harness.frame:GetConnections()).toBe(idle)
		expect(shown()).toBe("1,000")
	end)
end)
