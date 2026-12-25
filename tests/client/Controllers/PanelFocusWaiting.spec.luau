--!strict
-- Tests for the focus of a gamepad while a button waits for the server: it stays on that button, so that
-- another press of `A` does not close the panel.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Device = require(ReplicatedStorage.Tests.client.Device)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
local FakeShop = require(ReplicatedStorage.Tests.fakes.FakeShop)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local jest = JestGlobals.jest

-- Nothing has an id: the buttons say TEST, whatever ids the game's own shop has.
jest.mock(ReplicatedStorage.Shared.Config.Shop, function()
	return FakeShop.configWith({})
end)

-- Each test mounts the whole interface, which on a busy PC takes seconds.
local function it(name: string, run: () -> ())
	JestGlobals.it(name, run, 60000)
end

local harness: ClientHarness.Harness
local device: Device.Device
local ctx: ClientContext.ClientContext
local watch: Probe.Watch

local function frames(count: number)
	for _ = 1, count do
		task.wait()
		ClientHarness.advance(harness, 1 / 60)
	end
end

beforeEach(function()
	jest.resetModules()
	watch = Probe.watch()
	harness = ClientHarness.new()
	device = Device.mount(harness, Device.Screens.Desktop)
	ctx = device.ctx
	ClientHarness.setPreferredInput(harness, Enum.PreferredInput.Gamepad)
	harness.ownPosition = Steps.home
	Steps.push(
		harness,
		Steps.trip(0, {
			coins = 3200000,
			speed = 10000,
			rebirths = 1,
			pen = Steps.pen(6),
			penCapacity = 10,
		})
	)
	ClientHarness.advance(harness, 0.3)
end)

afterEach(function()
	device.destroy()
end)

-- Presses `A` on the button `name`, which takes the focus.
local function activate(name: string)
	harness.selected = device.area:FindFirstChild(name, true) :: GuiObject
	frames(1)
	Probe.handlers(watch, device.area, name).activate(Enum.UserInputType.Gamepad1)
	frames(1)
end

local function focus(): string
	return if harness.selected then harness.selected.Name else "nothing"
end

describe("The focus while a button waits", function()
	it("stays on Sell until the server answers", function()
		local answer = Probe.holdAnswer(harness, "SellBeast", "no_such_beast")
		ctx.PanelControls.open("Pen")
		frames(8)
		activate("SellButton")
		ClientHarness.advance(harness, 1)
		activate("SellButton")
		frames(40)

		expect(Probe.isEnabled(device.area, "SellButton")).toBe(false)
		expect(focus()).toBe("SellButton")
		answer()
		frames(2)
		expect(focus()).toBe("SellButton")
		expect(Probe.isEnabled(device.area, "SellButton")).toBe(true)
	end)

	it("stays on Rebirth until the server answers", function()
		local answer = Probe.holdAnswer(harness, "Rebirth", "needs_coins")
		ctx.PanelControls.open("Rebirth")
		frames(8)
		activate("RebirthButton")
		ClientHarness.advance(harness, 1)
		activate("RebirthButton")
		frames(40)

		expect(Probe.isEnabled(device.area, "RebirthButton")).toBe(false)
		expect(focus()).toBe("RebirthButton")
		answer()
		frames(2)
		expect(focus()).toBe("RebirthButton")
		expect(ctx.PanelControls.current()).toBe("Rebirth")
	end)
end)

describe("The focus while the collection or the shop waits", function()
	it("stays on Claim until the server answers", function()
		local answer = Probe.holdAnswer(harness, "ClaimCollectionReward", "not_ready")
		local obtained = {}
		for _, rarity in { "common", "uncommon", "rare", "epic" } do
			obtained[`meadow_{rarity}`] = { Normal = true }
		end
		local listener = assert(harness.stateListener, "expected ClientState to be listening")
		listener({ values = { collection = { obtained = obtained, claimed = {} } }, cleared = {} })
		ctx.PanelControls.open("Index")
		frames(8)
		activate("RewardButton")
		frames(40)

		expect(Probe.isEnabled(device.area, "RewardButton")).toBe(false)
		expect(focus()).toBe("RewardButton")
		answer()
		frames(2)
		expect(focus()).toBe("RewardButton")
		expect(Probe.isEnabled(device.area, "RewardButton")).toBe(true)
	end)

	it("stays on the row of the shop until the server answers", function()
		local answer = Probe.holdAnswer(harness, "BuyProduct", "busy")
		-- Every id is 0: it is the only row with this button.
		ShopSteps.push(harness, { forSale = { "SpeedX2" } })
		ctx.PanelControls.open("Shop")
		frames(8)
		activate("TestButton")
		frames(40)

		expect(Probe.isEnabled(device.area, "TestButton")).toBe(false)
		expect(focus()).toBe("TestButton")
		answer()
		frames(2)
		expect(focus()).toBe("TestButton")
		expect(ctx.PanelControls.current()).toBe("Shop")
	end)
end)
