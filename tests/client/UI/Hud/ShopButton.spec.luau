--!strict
-- Tests for ShopButton: it opens the shop, calls while the next step of the ladder is for sale and
-- stays clear of the rest of the HUD. HudLayout.spec checks it in the busier scenes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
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
-- The HUD layer in its own px on a phone of 667 x 375, on one of 844 x 390 with 47 px of margin at
-- each side and on a tablet of 1024 x 768, all less Roblox's top bar; and on the smallest phone.
local SIZES = table.freeze({
	Vector2.new(832, 395),
	Vector2.new(937, 414),
	Vector2.new(1050, 727),
	Vector2.new(800, 377),
})
-- The smallest a finger hits reliably, in real px.
local TOUCH = 44
local PIECES = {
	"PanelButtons",
	"SleepBar",
	"CoinsCounter",
	"SpeedCounter",
	"SprintButton",
	"CalmButton",
	"CaptureButton",
	"ShopButton",
}

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local watch: Probe.Watch
local built: { ClientContext.ScreenHandle }

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	watch = Probe.watch()
	built = {}
end)

local function unmount()
	for _, screen in built do
		screen.destroy()
	end
	built = {}
end

afterEach(function()
	unmount()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- Builds each piece, required when it is mounted: every test starts from fresh modules.
local BUILD: { [string]: (layer: Frame) -> ClientContext.ScreenHandle } = {
	PanelButtons = function(layer)
		return require(UI.Hud.PanelButtons).build(layer, ctx)
	end,
	SleepBar = function(layer)
		return require(UI.Hud.SleepBar).build(layer, ctx)
	end,
	CoinsCounter = function(layer)
		return require(UI.Hud.CoinsCounter).build(layer, ctx)
	end,
	SpeedCounter = function(layer)
		return require(UI.Hud.SpeedCounter).build(layer, ctx)
	end,
	SprintButton = function(layer)
		return require(UI.Hud.SprintButton).build(layer, ctx)
	end,
	CalmButton = function(layer)
		return require(UI.Hud.CalmButton).build(layer, ctx)
	end,
	CaptureButton = function(layer)
		return require(UI.Hud.CaptureButton).build(layer, ctx)
	end,
	ShopButton = function(layer)
		return require(UI.Hud.ShopButton).build(layer, ctx)
	end,
}

-- The pieces of the HUD named `names` on a layer of `size`, laid out.
local function mountOn(size: Vector2, names: { string }): Frame
	unmount()
	local layer = Instance.new("Frame")
	layer.Size = UDim2.fromOffset(size.X, size.Y)
	layer.Parent = stage
	for _, name in names do
		built[#built + 1] = BUILD[name](layer)
	end
	task.wait()
	task.wait()
	return layer
end

local function shopButton(layer: Instance): GuiObject
	local button = layer:FindFirstChild("OpenShop", true)
	assert(button and button:IsA("GuiObject"), "expected the button of the shop")
	return button
end

-- Whether the button pulses: Motion holds one more pulse than without it.
local function pulses(): boolean
	return require(UI.Motion).activeCount() > 0
end

describe("ShopButton", function()
	it("opens the shop", function()
		local layer = mountOn(SIZES[1], { "ShopButton" })

		Probe.handlers(watch, layer, "OpenShop").activate(nil)

		expect(ctx.PanelControls.current()).toBe("Shop")
	end)

	it("is at least 44 px at the smallest scale", function()
		local smallest = require(UI.Theme).Sizes.MinScale
		for _, size in SIZES do
			local button = shopButton(mountOn(size, { "ShopButton" }))

			expect(button.AbsoluteSize.X * smallest).toBeGreaterThanOrEqual(TOUCH)
			expect(button.AbsoluteSize.Y * smallest).toBeGreaterThanOrEqual(TOUCH)
		end
	end)

	it("calls while the next step is for sale, until the shop was opened once", function()
		mountOn(SIZES[1], { "ShopButton" })
		ShopSteps.push(harness, { step = 1, forSale = { "SpeedX2" } })
		expect(pulses()).toBe(false)

		ShopSteps.push(harness, { step = 1, forSale = { "SpeedX2", "SpeedX4" } })
		expect(pulses()).toBe(true)

		ctx.PanelControls.open("Shop")
		ctx.PanelControls.close()
		ShopSteps.push(harness, { step = 2, forSale = { "SpeedX8" } })
		expect(pulses()).toBe(false)
	end)
end)

describe("ShopButton taken down", function()
	it("leaves nothing connected, pulsing or following the size of the screen", function()
		local before = ShopSteps.followers(ctx)
		local layer = mountOn(SIZES[3], { "ShopButton" })
		ShopSteps.push(harness, { forSale = { "SpeedX2" } })
		expect(pulses()).toBe(true)
		expect(ShopSteps.followers(ctx)).never.toEqual(before)
		local root = built[1].instance
		assert(root:IsA("GuiObject"), "expected the root of the button")
		local size = root.Size

		unmount()

		expect(ShopSteps.followers(ctx)).toEqual(before)
		expect(pulses()).toBe(false)
		expect(#layer:GetChildren()).toBe(0)
		-- A phone's layer: the button would be a tile.
		layer.Size = UDim2.fromOffset(SIZES[1].X, SIZES[1].Y)
		task.wait()
		expect(root.Size).toEqual(size)
	end)
end)

-- The buttons, bars, pills and their icons drawn on `layer`, but for those of the shop.
local function others(layer: Frame): { GuiObject }
	local found: { GuiObject } = {}
	for _, piece in layer:GetDescendants() do
		local counts = piece:IsA("GuiButton")
			or piece.Name == "ProgressBar"
			or piece.Name == "Pill"
			or string.find(piece.Name, "Icon$") ~= nil
		if counts and piece:IsA("GuiObject") and piece:FindFirstAncestor("ShopButton") == nil then
			table.insert(found, piece)
		end
	end
	return found
end

describe("ShopButton in the HUD", function()
	it("touches no other piece of the HUD at any size", function()
		local cargo = {}
		for index = 1, 6 do
			local bar =
				{ id = `b{index}`, species = "meadow_common", value = 90, at = 1000, rate = 0 }
			table.insert(cargo, bar)
		end
		ShopSteps.pushRaw(harness, { trip = cargo, calmCharges = 2 })
		-- A sleeping beast in reach brings Capture.
		ClientHarness.beast(harness, "Sleeping", Vector3.new(3, 0, 0))
		ClientHarness.check(harness)

		local wrong = {}
		for _, size in SIZES do
			local layer = mountOn(size, PIECES)
			local shop, pieces = shopButton(layer), others(layer)
			local from, to = shop.AbsolutePosition, shop.AbsolutePosition + shop.AbsoluteSize
			-- Four panels, six bars, two counters, Sprint, Calm and Capture, at the least.
			expect(#pieces).toBeGreaterThanOrEqual(15)
			for _, piece in pieces do
				local start = piece.AbsolutePosition
				local stop = start + piece.AbsoluteSize
				if from.X < stop.X and start.X < to.X and from.Y < stop.Y and start.Y < to.Y then
					table.insert(wrong, `{size}: {piece:GetFullName()}`)
				end
			end
		end

		expect(table.concat(wrong, " | ")).toBe("")
	end)
end)
