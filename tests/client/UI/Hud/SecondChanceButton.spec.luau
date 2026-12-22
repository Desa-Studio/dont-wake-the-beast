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

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI

-- The ids of the shop: a test changes that of the Second Chance before it mounts the button.
local ids = { SecondChance = 103 }
jest.mock(ReplicatedStorage.Shared.Config.Shop, function()
	return ShopSteps.configWith(ids)
end)

local TITLE = "Save your beast!"
local REQUEST = "SecondChanceRequest"
local BUY, CLOSE = "SaveBeast", "NoThanks"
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

-- The button, and the shop button with it, on a layer of `size`.
local function mount(size: Vector2?): Frame
	local layer = Instance.new("Frame")
	local px = size or SIZES[1]
	layer.Size = UDim2.fromOffset(px.X, px.Y)
	layer.Parent = stage
	table.insert(built, require(UI.Hud.ShopButton).build(layer, ctx))
	table.insert(built, require(UI.Hud.SecondChanceButton).build(layer, ctx))
	task.wait()
	task.wait()
	return layer
end

-- Opens the window the way the server does, or changes it.
local function open(more: { [string]: unknown }?)
	local now = harness.clock:now()
	local window: { [string]: unknown } = { openedAt = now, endsAt = now + 5, requested = false }
	for key, value in more or {} do
		window[key] = value
	end
	ShopSteps.pushRaw(harness, { escape = window })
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
		expect(Probe.shows(root, `{TITLE} 5`)).toBe(true)
		expect(Probe.buttonText(root, BUY)).toBe(`Second Chance {robux} 39`)
		expect(Probe.isEnabled(root, BUY)).toBe(true)
	end)

	it("shows a window that was open before the screen was built", function()
		open()

		expect(rootOf(mount()).Visible).toBe(true)
	end)

	it("counts down to the end of the window", function()
		local root = rootOf(mount())
		open()
		expect(Probe.shows(root, `{TITLE} 5`)).toBe(true)

		ClientHarness.advance(harness, 2)

		expect(Probe.shows(root, `{TITLE} 3`)).toBe(true)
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
		-- No number that hurries, and nothing that pulses.
		expect(Probe.shows(root, TITLE)).toBe(true)
		expect(require(UI.Motion).activeCount()).toBe(0)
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

		ShopSteps.pushRaw(harness, {}, { "escape" })

		expect(Stage.waitFor(function()
			return not root.Visible
		end)).toBe(true)
		expect(require(UI.Motion).activeCount()).toBe(0)
	end)

	it("closes with one tap, asks for nothing and comes back for the next window", function()
		local root = rootOf(mount())
		open()

		Probe.handlers(watch, root, CLOSE).activate(nil)

		expect(Stage.waitFor(function()
			return not root.Visible
		end)).toBe(true)
		ClientHarness.advance(harness, 1)
		expect(root.Visible).toBe(false)
		expect(asks()).toBe(0)

		ShopSteps.pushRaw(harness, {}, { "escape" })
		harness.clock:advance(10)
		open()
		expect(root.Visible).toBe(true)
	end)
end)

-- Six beasts in the biggest cart, or one in the arms.
local function carry(count: number)
	local cargo = {}
	for index = 1, count do
		table.insert(cargo, {
			id = `b{index}`,
			species = "meadow_rare",
			value = 0,
			at = 1000,
			rate = 0,
		})
	end
	local cage = { value = 0, at = 1000, rate = 0 }
	local cart = { index = 5, slots = 6, mode = "out", cage = cage, cageMax = 300 }
	ShopSteps.pushRaw(harness, { trip = cargo, cart = if count > 1 then cart else nil })
end

local function covers(one: GuiObject, other: GuiObject): boolean
	local from, to = one.AbsolutePosition, one.AbsolutePosition + one.AbsoluteSize
	local start, stop = other.AbsolutePosition, other.AbsolutePosition + other.AbsoluteSize
	return from.X < stop.X and start.X < to.X and from.Y < stop.Y and start.Y < to.Y
end

describe("SecondChanceButton in the HUD", function()
	it("stays in the top half with six beasts", function()
		carry(6)
		open()
		for _, size in SIZES do
			local layer = mount(size)
			local root = rootOf(layer)

			local bottom = root.AbsolutePosition.Y + root.AbsoluteSize.Y - layer.AbsolutePosition.Y
			expect(bottom).toBeLessThanOrEqual(size.Y / 2)
			expect(root.AbsolutePosition.Y - layer.AbsolutePosition.Y).toBeGreaterThan(0)
		end
	end)

	it("clears the shop button and is as easy to close as to press", function()
		carry(1)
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
			Stage.settle(function()
				return buy.AbsoluteSize.Y
			end, close.Size.Y.Offset)

			expect(covers(rootOf(layer), shop)).toBe(false)
			expect(covers(buy, close)).toBe(false)
			for _, button in { buy, close } do
				expect(button.AbsoluteSize.X * smallest).toBeGreaterThanOrEqual(TOUCH)
				expect(button.AbsoluteSize.Y * smallest).toBeGreaterThanOrEqual(TOUCH)
			end
		end
	end)
end)
