--!strict
-- Tests for the keys on the buttons of the HUD: Shift leaves the picture of the Sprint tile in sight, and
-- F does at once what the button of the cart offers.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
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
local PHONE = Vector2.new(832, 395)

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.preferredInput = Enum.PreferredInput.KeyboardAndMouse
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

describe("SprintButton on a phone with a keyboard", function()
	it("shows its key clear of the picture", function()
		local layer = Instance.new("Frame")
		layer.Size = UDim2.fromOffset(PHONE.X, PHONE.Y)
		layer.Parent = stage
		task.wait()
		screen = require(UI.Hud.SprintButton).build(layer, ctx)
		task.wait()
		local key = screen.instance:FindFirstChild("KeyHint", true)
		local icon = screen.instance:FindFirstChild("SprintIcon", true)
			or screen.instance:FindFirstChildWhichIsA("ImageLabel", true)
		assert(key and key:IsA("GuiObject") and key.Visible, "expected the key")
		assert(icon and icon:IsA("GuiObject"), "expected the picture")

		Stage.still(layer)
		local over = key.AbsolutePosition.Y + key.AbsoluteSize.Y - icon.AbsolutePosition.Y
		expect(over).toBeLessThan(icon.AbsoluteSize.Y / 3)
	end)
end)

describe("The key of the cart", function()
	-- Beside the parked cart of plot 1, the local player's own.
	local PARKED = WorldLayout.plot(1).cart

	local function mount(mode: string)
		screen = require(UI.Hud.CartHud).build(stage, ctx)
		harness.ownPosition = Vector3.new(PARKED.x + 5, 3, PARKED.z)
		local cage = { value = 100, at = 1000, rate = 0 }
		local cart = { index = 1, slots = 2, mode = mode, cage = cage, cageMax = 100 }
		ShopSteps.pushRaw(harness, { plot = 1, trip = {}, cart = cart, coins = 9000 })
		ClientHarness.advance(harness, 0.3)
	end

	it("takes the cart out at once, and parks it", function()
		mount("parked")
		ClientHarness.press(harness, "Cart")
		expect(ClientHarness.sentNames(harness)).toEqual({ "CartTakeOut" })
		screen.destroy()
		mount("out")
		ClientHarness.advance(harness, 1)
		ClientHarness.press(harness, "Cart")
		expect(ClientHarness.sentNames(harness)).toEqual({ "CartTakeOut", "CartPark" })
	end)

	it("does nothing behind a panel, nor far from home", function()
		mount("parked")
		ctx.PanelControls.open("Shop")
		ClientHarness.press(harness, "Cart")
		ctx.PanelControls.close()
		harness.ownPosition = Vector3.new(0, 3, -400)
		ClientHarness.advance(harness, 0.3)
		ClientHarness.press(harness, "Cart")
		expect(ClientHarness.sentNames(harness)).toEqual({})
	end)

	it("shows on the button", function()
		mount("parked")
		local key = screen.instance:FindFirstChild("KeyHint", true)
		assert(key and key:IsA("GuiObject"), "expected the key")
		expect(key.Visible).toBe(true)
		expect(Probe.shows(key, "F")).toBe(true)
	end)
end)
