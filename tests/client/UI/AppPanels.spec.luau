--!strict
-- Tests for App with a panel open: on a phone, where the panel covers nearly all of the screen, the HUD
-- goes with it and comes back; on a bigger screen it stays.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Device = require(ReplicatedStorage.Tests.client.Device)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local device: Device.Device

beforeEach(function()
	jest.resetModules()
end)

afterEach(function()
	device.destroy()
end)

-- Whether the HUD shows before a panel opens, while it is open and once it is closed.
local function shownOn(screen: string): { boolean }
	device = Device.mount(ClientHarness.new(), Device.Screens[screen])
	local shown = {}
	local function look()
		task.wait()
		table.insert(shown, Device.isShown(device, "OpenShop"))
	end
	look()
	device.ctx.PanelControls.open("Shop")
	look()
	device.ctx.PanelControls.close()
	look()
	return shown
end

describe("App with a panel open", function()
	it("takes the HUD of a phone away and gives it back", function()
		expect(shownOn("Phone")).toEqual({ true, false, true })
	end)

	it("leaves that of a tablet", function()
		expect(shownOn("Tablet")).toEqual({ true, true, true })
	end)
end)

describe("App with a finger on Calm", function()
	it("lets go of it when a panel takes the HUD away, and not when it stays", function()
		local released = {}
		for _, screen in { "Phone", "Tablet" } do
			jest.resetModules()
			device = Device.mount(ClientHarness.new(), Device.Screens[screen])
			task.wait()
			local release = jest.spyOn(device.ctx.Input, "release")
			device.ctx.PanelControls.open("Shop")
			task.wait()
			table.insert(released, #release.mock.calls > 0)
			if screen == "Phone" then
				device.destroy()
			end
		end
		expect(released).toEqual({ true, false })
	end)
end)

describe("App before the player's data comes", function()
	it("shows no button that is about to go, and then all the HUD at once", function()
		local harness = ClientHarness.new()
		device = Device.mount(harness, Device.Screens.Phone, true)
		task.wait()
		expect(Device.isShown(device, "OpenShop")).toBe(false)
		expect(Device.isShown(device, "SprintButton")).toBe(false)

		ShopSteps.pushRaw(harness, { coins = 0, tutorial = { step = 1, goal = "capture" } })
		task.wait()
		expect(Device.isShown(device, "TutorialHint")).toBe(true)
		expect(Device.isShown(device, "OpenShop")).toBe(false)
	end)
end)
