--!strict
-- Tests for SecondChanceButton: it offers to save the beast while the escape window is open, once,
-- with its price when Roblox gave one, and closing it is one tap too (decision D89).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)
local FakeShop = require(ReplicatedStorage.Tests.fakes.FakeShop)

local afterEach, beforeEach = JestGlobals.afterEach, JestGlobals.beforeEach
local describe, expect, it = JestGlobals.describe, JestGlobals.expect, JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI

-- The ids of the shop: a test changes that of the Second Chance before it mounts the button.
local ids = { SecondChance = 103 }
jest.mock(ReplicatedStorage.Shared.Config.Shop, function()
	return ShopSteps.configWith(ids)
end)
jest.mock(ReplicatedStorage.Shared.Rules.ShopIds, function()
	return FakeShop.testGame
end)

local TITLE, REQUEST = "Save your beast!", "SecondChanceRequest"
local BUY, CLOSE, DECLINE = "SaveBeast", "NoThanks", "SecondChanceDecline"
-- The layer of the HUD, in its own px, on a phone of 667 x 375, the smallest phone, one of 844 x 390
-- with margins, a tablet of 1024 x 768 and a PC of 1920 x 1080.
local SIZES = table.freeze({
	Vector2.new(832, 395),
	Vector2.new(800, 377),
	Vector2.new(937, 414),
	Vector2.new(1050, 727),
	Vector2.new(1627, 866),
})
-- The smallest a finger hits reliably, in real px.
local TOUCH = 44
-- Longer than the button ignores presses once a window started, and less than it.
local READY, TOO_SOON = 0.5, 0.3

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local watch: Probe.Watch
local built: { ClientContext.ScreenHandle }

-- Boots the client against a Roblox that asks `price` for the Second Chance, or gives none.
local function boot(id: number, price: number?)
	ids.SecondChance = id
	jest.resetModules()
	harness = ClientHarness.new()
	harness.priceOf = function(): number?
		return price
	end
	ctx = ClientHarness.boot(harness)
	watch = Probe.watch()
end

-- The button, and the buttons that always show with it, on a layer of `size`.
local function mount(size: Vector2?): Frame
	local layer = Instance.new("Frame")
	local px = size or SIZES[1]
	layer.Size = UDim2.fromOffset(px.X, px.Y)
	layer.Parent = stage
	table.insert(built, require(UI.Hud.PanelButtons).build(layer, ctx))
	table.insert(built, require(UI.Hud.SecondChanceButton).build(layer, ctx))
	task.wait()
	task.wait()
	return layer
end

-- Starts a window the way the server does.
local function arrive(more: { [string]: unknown }?)
	local now = harness.clock:now()
	local window: { [string]: unknown } = { openedAt = now, endsAt = now + 10, requested = false }
	for key, value in more or {} do
		window[key] = value
	end
	ShopSteps.pushRaw(harness, { escape = window })
end

-- The same, and lets the moment pass in which the button ignores presses.
local function open(more: { [string]: unknown }?)
	arrive(more)
	harness.clock:advance(READY)
end

local function rootOf(layer: Instance): Frame
	local root = layer:FindFirstChild("SecondChanceButton")
	assert(root and root:IsA("Frame"), "expected the Second Chance button")
	return root
end

-- How many requests for a Second Chance the server got.
local function asks(): number
	local count = 0
	for _, name in ClientHarness.sentNames(harness) do
		count += if name == REQUEST then 1 else 0
	end
	return count
end

beforeEach(function()
	stage = Stage.mount()
	built = {}
	boot(103, 39)
end)

afterEach(function()
	for _, screen in built do
		screen.destroy()
	end
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

describe("SecondChanceButton", function()
	it("shows while the window is open", function()
		local root = rootOf(mount())
		ShopSteps.push(harness, { forSale = { "SecondChance" } })
		expect(root.Visible).toBe(false)

		open()

		local robux = require(UI.Theme).Shop.Robux
		expect(root.Visible).toBe(true)
		expect(Probe.shows(root, TITLE)).toBe(true)
		expect(Probe.buttonText(root, BUY)).toBe(`Second Chance {robux} 39`)
		expect(Probe.isEnabled(root, BUY)).toBe(true)
		-- Nothing pulses: the offer hurries nobody (spec 012, AP).
		expect(require(UI.Motion).activeCount()).toBe(0)
	end)

	it("shows a window that was open before the screen was built", function()
		open()

		expect(rootOf(mount()).Visible).toBe(true)
	end)
end)

describe("SecondChanceButton prices", function()
	it("works without a price", function()
		ClientHarness.destroy(harness)
		boot(103, nil)
		local root = rootOf(mount())

		open()

		expect(Probe.buttonText(root, BUY)).toBe("Second Chance")
		Probe.handlers(watch, root, BUY).activate(nil)
		expect(asks()).toBe(1)
	end)

	it("says TEST on a trial server", function()
		ClientHarness.destroy(harness)
		boot(0, nil)
		local root = rootOf(mount())
		ShopSteps.push(harness, { forSale = { "SecondChance" } })

		open()

		expect(Probe.buttonText(root, BUY)).toBe("Second Chance TEST")
	end)
end)

describe("SecondChanceButton once pressed", function()
	it("asks once", function()
		local root = rootOf(mount())
		open()

		Probe.handlers(watch, root, BUY).activate(nil)
		Probe.handlers(watch, root, BUY).activate(nil)

		expect(asks()).toBe(1)
	end)

	it("waits quietly once asked", function()
		local root = rootOf(mount())
		open({ endsAt = harness.clock:now() + 30, requested = true })

		ClientHarness.advance(harness, 2)

		expect(Probe.buttonText(root, BUY)).toBe("Waiting…")
		expect(Probe.isEnabled(root, BUY)).toBe(false)
		expect(Probe.shows(root, TITLE)).toBe(true)
		expect(require(UI.Motion).activeCount()).toBe(0)
	end)

	it("only hides when it is closed while Roblox answers", function()
		local root = rootOf(mount())
		open({ endsAt = harness.clock:now() + 30, requested = true })
		Probe.handlers(watch, root, CLOSE).activate(nil)
		expect(ClientHarness.sentNames(harness)).toEqual({})
	end)

	it("can be pressed again after a refusal", function()
		harness.answers[REQUEST] = function()
			return { ok = false, code = "busy" }
		end
		local root = rootOf(mount())
		open()

		Probe.handlers(watch, root, BUY).activate(nil)

		expect(Probe.isEnabled(root, BUY)).toBe(true)
		expect(Probe.buttonText(root, BUY)).never.toBe("Waiting…")
		Probe.handlers(watch, root, BUY).activate(nil)
		expect(asks()).toBe(2)
	end)
end)

describe("SecondChanceButton going away", function()
	it("goes away when the window closes", function()
		local root = rootOf(mount())
		open()
		expect(root.Visible).toBe(true)

		ShopSteps.pushRaw(harness, {}, { "escape" })

		expect(Stage.waitFor(function()
			return not root.Visible
		end)).toBe(true)
		expect(require(UI.Motion).activeCount()).toBe(0)
	end)

	it("closes with one tap, lets the beast go and comes back for the next window", function()
		local root = rootOf(mount())
		open()

		Probe.handlers(watch, root, CLOSE).activate(nil)

		expect(Stage.waitFor(function()
			return not root.Visible
		end)).toBe(true)
		ClientHarness.advance(harness, 1)
		expect(root.Visible).toBe(false)
		-- The server does not wait for the time to pass.
		expect(ClientHarness.sentNames(harness)).toEqual({ DECLINE })

		ShopSteps.pushRaw(harness, {}, { "escape" })
		harness.clock:advance(10)
		open()
		expect(root.Visible).toBe(true)
	end)
end)

describe("SecondChanceButton over a panel", function()
	it("closes the panel that is open when a window starts, once", function()
		mount()
		ctx.PanelControls.open("Pen")
		local openedAt = harness.clock:now()
		arrive()
		expect(ctx.PanelControls.current()).toBeNil()

		-- The player opens another one: this window leaves it alone.
		ctx.PanelControls.open("Upgrades")
		ClientHarness.advance(harness, 1)
		arrive({ openedAt = openedAt })
		expect(ctx.PanelControls.current()).toBe("Upgrades")
		-- Nor does a key buy what the panel hides.
		ctx.Input.ActionBegan:Fire("SaveBeast")
		expect(asks()).toBe(0)

		ShopSteps.pushRaw(harness, {}, { "escape" })
		arrive()
		expect(ctx.PanelControls.current()).toBeNil()
	end)

	it("ignores the press of a finger that was already coming down", function()
		local root = rootOf(mount())
		arrive()

		Probe.handlers(watch, root, CLOSE).activate(nil)
		Probe.handlers(watch, root, BUY).activate(nil)
		harness.clock:advance(TOO_SOON)
		Probe.handlers(watch, root, BUY).activate(nil)
		ctx.Input.ActionBegan:Fire("SaveBeast")
		expect(asks()).toBe(0)

		harness.clock:advance(READY - TOO_SOON)
		Probe.handlers(watch, root, BUY).activate(nil)
		expect(asks()).toBe(1)
	end)
end)

describe("SecondChanceButton with nothing to sell", function()
	it("sells nothing once the time is up", function()
		local root = rootOf(mount())
		open()
		-- Before the frame that turns the button off, too.
		harness.clock:advance(10)
		Probe.handlers(watch, root, BUY).activate(nil)
		ctx.Input.ActionBegan:Fire("SaveBeast")
		expect(asks()).toBe(0)

		ClientHarness.advance(harness, 0)
		expect(root.Visible).toBe(true)
		expect(Probe.isEnabled(root, BUY)).toBe(false)
		expect(Probe.isEnabled(root, CLOSE)).toBe(true)
		expect(require(UI.Motion).activeCount()).toBe(0)
	end)

	it("sells nothing after it was closed, nor without a window", function()
		local root = rootOf(mount())
		ctx.Input.ActionBegan:Fire("SaveBeast")
		open()
		Probe.handlers(watch, root, CLOSE).activate(nil)
		Probe.handlers(watch, root, BUY).activate(nil)
		ctx.Input.ActionBegan:Fire("SaveBeast")

		expect(asks()).toBe(0)
	end)
end)

describe("SecondChanceButton without a finger", function()
	it("asks with the key or the gamepad button of its own action", function()
		local root = rootOf(mount())
		open()
		local action = assert(harness.inputOwner:FindFirstChild("SaveBeast", true), "no action")
		local key = Instance.new("InputBinding")
		key.Type = Enum.InputBindingType.Scriptable
		key.Parent = action

		key:Fire(true)

		expect(Stage.waitFor(function()
			return asks() == 1
		end)).toBe(true)
		expect(root:FindFirstChild("KeyHint", true)).never.toBeNil()
		key:Destroy()
	end)
end)

-- What shares the top of `layer` with the offer: the counters with their icons, and a toast.
local function surround(layer: Frame): { GuiObject }
	table.insert(built, require(UI.Hud.CoinsCounter).build(layer, ctx))
	table.insert(built, require(UI.Hud.SpeedCounter).build(layer, ctx))
	table.insert(built, require(UI.Hud.TopToasts).build(layer, layer, ctx))
	require(UI.Primitives.Toast).show("Message", "info")
	task.wait()
	local pieces: { GuiObject } = {}
	for _, piece in layer:GetDescendants() do
		local counts = string.find("Amount Toast", piece.Name) or string.find(piece.Name, "Icon$")
		if piece:IsA("GuiObject") and piece.Visible and counts then
			table.insert(pieces, piece)
		end
	end
	assert(#pieces >= 5, "expected two counters with their icons, and a toast")
	return pieces
end

describe("SecondChanceButton in the HUD", function()
	it("stays off the middle with six beasts, at the bottom of a phone", function()
		ShopSteps.carry(harness, 6)
		open()
		for _, size in SIZES do
			local layer = mount(size)
			local root = rootOf(layer)

			local top = root.AbsolutePosition.Y - layer.AbsolutePosition.Y
			local bottom = top + root.AbsoluteSize.Y
			expect(bottom <= size.Y / 2 or top > size.Y / 2).toBe(true)
			expect(top > size.Y / 2).toBe(size.Y < 560)
			expect(top > 0 and bottom < size.Y).toBe(true)
		end
	end)

	it("clears the shop button and is as easy to close as to press", function()
		ShopSteps.carry(harness, 1)
		open()
		local smallest = require(UI.Theme).Sizes.MinScale
		for _, size in SIZES do
			local layer = mount(size)
			local buy, close = layer:FindFirstChild(BUY, true), layer:FindFirstChild(CLOSE, true)
			local shop = layer:FindFirstChild("OpenShop", true)
			assert(buy and buy:IsA("GuiObject"), "expected the button that buys")
			assert(close and close:IsA("GuiObject"), "expected the button that closes")
			assert(shop and shop:IsA("GuiObject"), "expected the shop button")

			-- It is measured once it has sprung in.
			Stage.rest(layer)

			expect(Stage.covers(rootOf(layer), shop)).toBe(false)
			for _, piece in surround(layer) do
				expect(`{piece} {Stage.covers(rootOf(layer), piece)}`).toBe(`{piece} false`)
			end
			expect(Stage.covers(buy, close)).toBe(false)
			for _, button in { buy, close } do
				expect(button.AbsoluteSize.X * smallest).toBeGreaterThanOrEqual(TOUCH)
				expect(button.AbsoluteSize.Y * smallest).toBeGreaterThanOrEqual(TOUCH)
			end
		end
	end)
end)
