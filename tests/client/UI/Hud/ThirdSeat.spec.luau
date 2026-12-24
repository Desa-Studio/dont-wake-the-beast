--!strict
-- Tests for ThirdSeat: a phone shows three buttons at home at most, whatever is beside the player.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local PHONE, TABLET = Vector2.new(832, 395), Vector2.new(1050, 727)

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local watch: Probe.Watch
local stage: ScreenGui
local layer: Frame
local built: { ClientContext.ScreenHandle }

beforeEach(function()
	jest.resetModules()
	watch = Probe.watch()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	built = {}
end)

afterEach(function()
	for _, screen in built do
		screen.destroy()
	end
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function mountOn(size: Vector2)
	layer = Instance.new("Frame")
	layer.Size = UDim2.fromOffset(size.X, size.Y)
	layer.Parent = stage
	task.wait()
	built = {
		require(UI.Hud.PanelButtons).build(layer, ctx),
		require(UI.Hud.CartHud).build(layer, ctx),
		require(UI.Hud.TreadmillPrompt).build(layer, ctx),
		require(UI.Hud.EnergyDrinkButton).build(layer, ctx),
		require(UI.Hud.SprintButton).build(layer, ctx),
		require(UI.Hud.CalmButton).build(layer, ctx),
	}
end

-- The names of the buttons that `layer` draws, in order, for a player at `place` with a cart in `mode`.
local function buttonsAt(place: Vector3, mode: string): string
	local cage = { value = 100, at = 1000, rate = 0 }
	local cart = { index = 5, slots = 6, mode = mode, cage = cage, cageMax = 300, repairAt = 1020 }
	harness.ownPosition = place
	Steps.push(harness, { plot = 1, coins = 1e6, calmCharges = 2, cart = cart })
	ClientHarness.check(harness)
	local names: { string } = {}
	for _, piece in layer:GetDescendants() do
		if not piece:IsA("GuiButton") then
			continue
		end
		local current: Instance? = piece
		while current and current ~= layer and (current :: any).Visible do
			current = current.Parent
		end
		if current == layer then
			table.insert(names, piece.Name)
		end
	end
	table.sort(names)
	return table.concat(names, " ")
end

describe("ThirdSeat", function()
	it("leaves three buttons on a phone at home, the shop and the menu among them", function()
		mountOn(PHONE)
		expect(buttonsAt(Steps.home, "parked")).toBe("IndexButton MoreButton OpenShop")
		expect(buttonsAt(Steps.cart, "parked")).toBe("CartButton MoreButton OpenShop")
		expect(buttonsAt(Steps.cart, "broken")).toBe("MoreButton OpenShop RepairButton")
		expect(buttonsAt(Steps.treadmill, "parked")).toBe("MoreButton OpenShop PromptButton")
		expect(buttonsAt(Steps.home, "parked")).toBe("IndexButton MoreButton OpenShop")
	end)

	it("has room for one of the cart and the treadmill, for who pulls the cart by it", function()
		mountOn(PHONE)
		-- Pulling it is a trip (Hud/Moment): "Button" is Sprint's.
		expect(buttonsAt(Steps.home, "out")).toBe("Button CartButton MoreButton OpenShop")
		expect(buttonsAt(Steps.treadmill, "out")).toBe("Button MoreButton OpenShop PromptButton")
	end)

	it("gives the index and the drink back to who trains", function()
		mountOn(PHONE)
		buttonsAt(Steps.treadmill, "parked")
		local training = { speed = 0, at = 1000, rate = 5, boostedUntil = 0 }
		Steps.push(harness, { training = training })

		local seen = buttonsAt(Steps.treadmill, "parked")
		expect(seen).toBe("DrinkButton IndexButton MoreButton OpenShop PromptButton")
	end)

	it("takes nothing from a bigger screen", function()
		mountOn(TABLET)
		local seen = buttonsAt(Steps.cart, "parked")
		expect(seen).toBe("CartButton IndexButton MoreButton OpenShop")
	end)

	it("pays for no repair with a press meant for the index", function()
		mountOn(PHONE)
		buttonsAt(Steps.home, "broken")
		buttonsAt(Steps.cart, "broken")
		local repair = Probe.handlers(watch, layer, "RepairButton")
		repair.activate(nil)
		local early = #ClientHarness.sentNames(harness)
		ClientHarness.advance(harness, require(UI.Theme).Cart.Settle + 0.05)
		repair.activate(nil)

		expect(early).toBe(0)
		expect(#ClientHarness.sentNames(harness)).toBe(1)
	end)
end)
