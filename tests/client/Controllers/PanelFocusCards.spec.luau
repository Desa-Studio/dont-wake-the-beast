--!strict
-- Tests for the focus in the windows of cards, the upgrades, the rebirth, the pen and the biomes, for a
-- player with a gamepad: where it starts and where it goes when its card leaves.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Device = require(ReplicatedStorage.Tests.client.Device)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local jest = JestGlobals.jest

local CLOSE_ORDER = 100
local WINDOWS: { ClientContext.PanelName } = { "Upgrades", "Pen", "Rebirth", "Biomes" }
table.freeze(WINDOWS)
local LEVELS = { Pen = 1, Feeder = 0, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 }
table.freeze(LEVELS)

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
	device = Device.mount(harness, Device.Screens.Phone)
	ctx = device.ctx
	ClientHarness.setPreferredInput(harness, Enum.PreferredInput.Gamepad)
	harness.ownPosition = Steps.home
	Steps.push(
		harness,
		Steps.trip(0, {
			coins = 3200000,
			speed = 10000,
			rebirths = 1,
			upgrades = LEVELS,
			biomes = { "Meadow" },
			pen = Steps.pen(6),
			penCapacity = 15,
		})
	)
	ClientHarness.advance(harness, 0.3)
end)

afterEach(function()
	device.destroy()
end)

-- The name of what has the focus, after that of its card when it is on one.
local function focus(): string
	local selected = harness.selected
	if selected == nil then
		return "nothing"
	end
	local face = selected:FindFirstAncestor("Face")
	local card = if face then face.Parent else nil
	return if card then `{card.Name} {selected.Name}` else selected.Name
end

describe("The focus in a window of cards", function()
	it("starts on the first card, or on what the window is for", function()
		local starts: { [string]: string } = {}
		for _, panel in WINDOWS do
			ctx.PanelControls.open(panel)
			frames(20)
			starts[panel] = focus()
			ctx.PanelControls.close()
			frames(2)
		end

		expect(starts).toEqual({
			Upgrades = "FeederCard BuyButton",
			Pen = "Beast1 SellButton",
			Rebirth = "RebirthButton",
			Biomes = "Hero UnlockButton",
		})
	end)

	it("can go to every button, and leaves the X for the last", function()
		for _, panel in WINDOWS do
			ctx.PanelControls.open(panel)
			frames(20)
			local window = assert(device.area:FindFirstChild(`{panel}Panel`, true), panel)
			local count = 0
			for _, button in window:GetDescendants() do
				if button:IsA("GuiButton") and button.Name ~= "Close" then
					count += 1
					expect({ button.Name, button.Selectable }).toEqual({ button.Name, true })
					expect(button.SelectionOrder).toBeLessThan(CLOSE_ORDER)
				end
			end
			expect(count).toBeGreaterThan(0)
			ctx.PanelControls.close()
			frames(2)
		end
	end)
end)

describe("The focus in the biggest pen there is", function()
	it("can go to every button of its last beast, awake or asleep, and row by row", function()
		local most = UpgradeRules.penCapacity(Upgrades.Pen.MaxLevel)
		local pen: { any } = Steps.pen(most) :: any
		pen[most - 1].wakesAt = harness.clock:now() + 600
		Steps.push(harness, { pen = pen, penCapacity = most })
		ctx.PanelControls.open("Pen")
		frames(20)

		local orders: { [string]: number } = {}
		for _, at in { 1, most - 1, most } do
			local card = assert(device.area:FindFirstChild(`Beast{at}`, true), `no card {at}`)
			for _, button in card:GetDescendants() do
				if button:IsA("GuiButton") then
					expect({ at, button.Name, button.Selectable }).toEqual({ at, button.Name, true })
					expect(button.SelectionOrder).toBeLessThan(CLOSE_ORDER)
					orders[`{button.Name}{at}`] = button.SelectionOrder
				end
			end
		end
		expect(orders[`WakeButton{most - 1}`]).toBeDefined()
		expect(orders[`SellButton{most}`]).toBeLessThan(orders.FollowButton1)
		expect(orders[`FollowButton{most}`]).toBeLessThan(orders.GrowButton1)
	end)
end)

describe("The focus while a first nap is asked for", function()
	it("starts on the first beast that would grow, and not on a sale out of sight", function()
		local pen: { any } = {}
		for _ = 1, 9 do
			table.insert(pen, { species = "meadow_rare", size = "Large" })
		end
		table.insert(pen, { species = "meadow_rare" })
		-- With Swamp next, and nothing to claim before the nap.
		Steps.push(harness, { pen = pen, goals = 7 })
		ctx.PanelControls.open("Pen")
		frames(40)

		expect(focus()).toBe("Beast10 GrowButton")
	end)
end)

describe("The focus after a sale", function()
	it("goes to the beast that takes the place of the one sold", function()
		ctx.PanelControls.open("Pen")
		frames(8)
		local card = assert(device.area:FindFirstChild("Beast4", true), "no fourth card")
		harness.selected = card:FindFirstChild("SellButton", true) :: GuiObject
		frames(1)
		for _ = 1, 2 do
			Probe.handlers(watch, card, "SellButton").activate(Enum.UserInputType.Gamepad1)
			ClientHarness.advance(harness, 1)
		end

		local pen = Steps.pen(6)
		table.remove(pen, 4)
		Steps.push(harness, { pen = pen })
		frames(3)

		expect(focus()).toBe("Beast4 SellButton")
	end)
end)

describe("The focus after a rebirth", function()
	it("leaves the window, which closes, and is right when it opens again", function()
		ctx.PanelControls.open("Rebirth")
		frames(20)
		local before = focus()
		Steps.push(harness, { speed = 0, coins = 0, rebirths = 2 })
		frames(40)

		local window = assert(device.area:FindFirstChild("RebirthPanel", true), "no window")
		local selected = harness.selected
		expect(before).toBe("RebirthButton")
		expect(ctx.PanelControls.current()).toBeNil()
		expect(selected ~= nil and selected:IsDescendantOf(window)).toBe(false)

		ctx.PanelControls.open("Rebirth")
		frames(20)
		expect(focus()).toBe("RebirthButton")
	end)
end)
