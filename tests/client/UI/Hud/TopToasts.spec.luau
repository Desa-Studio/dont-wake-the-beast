--!strict
-- Tests for TopToasts: the toasts share the top center with the Sleep bars, the row of the cart, the
-- offer of a Second Chance and the hints, and cover none.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
-- The layers in their own px: three phones, a tablet and a PC, as in SecondChanceButton.spec.
local PHONES = table.freeze({
	Vector2.new(832, 395),
	Vector2.new(800, 377),
	Vector2.new(937, 414),
})
local BIGGER = table.freeze({ Vector2.new(1050, 727), Vector2.new(1627, 866) })

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local built: { ClientContext.ScreenHandle }
local toasts: ClientContext.ScreenHandle

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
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

-- The offer, the hint and the toasts on a layer of `size`.
local function mount(size: Vector2): Frame
	unmount()
	local layer = Instance.new("Frame")
	layer.Size = UDim2.fromOffset(size.X, size.Y)
	layer.Parent = stage
	local offer = require(UI.Hud.SecondChanceButton).build(layer, ctx)
	local hint = require(UI.Hud.TutorialHint).build(layer, ctx)
	local calm = require(UI.Hud.CalmButton).build(layer, ctx)
	local barrier = require(UI.Hud.BarrierHint).build(layer, ctx)
	toasts = require(UI.Hud.TopToasts).build(layer, layer, ctx)
	built = { offer, hint, calm, barrier, toasts }
	task.wait()
	return layer
end

local function say(count: number)
	for index = 1, count do
		require(UI.Primitives.Toast).show(`Message {index}`, "info")
	end
	task.wait()
end

-- The toasts on screen, by their text.
local function rows(): { [string]: GuiObject }
	local found: { [string]: GuiObject } = {}
	for _, row in toasts.instance:GetChildren() do
		if row:IsA("GuiObject") and row.Visible then
			local label = row:FindFirstChild("Text", true)
			assert(label and label:IsA("TextLabel"), "expected the text of a toast")
			found[label.Text] = row
		end
	end
	return found
end

local function count(of: { [string]: GuiObject }): number
	local total = 0
	for _ in of do
		total += 1
	end
	return total
end

-- The part of the screen `name` that shows: its root, or the glass behind it.
local function pieceOf(layer: Frame, name: string): GuiObject
	local root = layer:FindFirstChild(name)
	assert(root and root:IsA("GuiObject") and root.Visible, `expected {name} on screen`)
	local backing = root:FindFirstChild("Backing", true)
	return if backing and backing:IsA("GuiObject") then backing else root
end

-- Whether `piece` is drawn: it and all it is in are visible.
local function shows(piece: Instance): boolean
	local current: Instance? = piece
	while current and current:IsA("GuiObject") do
		if not current.Visible then
			return false
		end
		current = current.Parent
	end
	return true
end

-- The bars and the buttons that show on `layer`.
local function targetsOf(layer: Frame): { GuiObject }
	local found: { GuiObject } = {}
	for _, piece in layer:GetDescendants() do
		local isTarget = piece.Name == "ProgressBar" or piece:IsA("GuiButton")
		if isTarget and piece:IsA("GuiObject") and shows(piece) then
			table.insert(found, piece)
		end
	end
	return found
end

-- Whether any toast touches `piece`, once each has sprung in.
local function touches(piece: GuiObject): boolean
	for _, row in rows() do
		Stage.settle(function()
			return row.AbsoluteSize.Y
		end, row.Size.Y.Offset)
		if Stage.covers(piece, row) then
			return true
		end
	end
	return false
end

local function openWindow()
	local now = harness.clock:now()
	ShopSteps.pushRaw(harness, { escape = { openedAt = now, endsAt = now + 5, requested = false } })
end

describe("TopToasts with an offer", function()
	it("stays clear of it at any size, with one beast or six", function()
		openWindow()
		for _, beasts in { 1, 6 } do
			ShopSteps.carry(harness, beasts)
			for _, sizes in { PHONES, BIGGER } do
				for _, size in sizes do
					local layer = mount(size)
					say(3)

					local offer = pieceOf(layer, "SecondChanceButton")
					-- The scale it springs in with.
					Stage.waitFor(function()
						return offer.AbsoluteSize.Y >= 105
					end)
					expect(`{size} {beasts} {touches(offer)}`).toBe(`{size} {beasts} false`)
				end
			end
		end
	end, 60000)

	it("shows all of them under it where there is room", function()
		openWindow()
		mount(BIGGER[1])
		say(3)

		expect(count(rows())).toBe(3)
	end)
end)

-- What the toasts cover of the bars and buttons of a HUD of each of `sizes`, with each of `loads` beasts.
local function coveredOn(sizes: { Vector2 }, loads: { number }): string
	local wrong = {}
	for _, beasts in loads do
		ShopSteps.carry(harness, beasts)
		for _, size in sizes do
			local layer = mount(size)
			table.insert(built, require(UI.Hud.SleepBar).build(layer, ctx))
			table.insert(built, require(UI.Hud.CartHud).build(layer, ctx))
			table.insert(built, require(UI.Hud.PanelButtons).build(layer, ctx))
			table.insert(built, require(UI.Hud.CaptureButton).build(layer, ctx))
			say(3)
			for _, piece in targetsOf(layer) do
				if touches(piece) then
					table.insert(wrong, `{size} {beasts} {piece:GetFullName()}`)
				end
			end
		end
	end
	return table.concat(wrong, " | ")
end

describe("TopToasts with cargo", function()
	it("never covers a Sleep bar, the cage, a broken cart nor a button, at any size", function()
		-- At home the button of the cart shows, and with a Calm in progress its button has a bar.
		harness.ownPosition = Steps.home
		ShopSteps.pushRaw(harness, { plot = 1, calm = { endsAt = 1002 }, calmCharges = 2 })

		expect(coveredOn(PHONES, { 0, 1, 2, 6 })).toBe("")
		expect(shows(assert(stage:FindFirstChild("CartButton", true), "no cart button"))).toBe(true)
		expect(coveredOn(BIGGER, { 0, 1, 2, 6 })).toBe("")
	end, 60000)

	it("never covers the hint of a barrier on a phone", function()
		harness.ownPosition = Steps.barrier
		ShopSteps.pushRaw(harness, { plot = 1, biomes = { "Meadow" }, calmCharges = 2 })

		expect(coveredOn(PHONES, { 1, 2, 6 })).toBe("")
		expect(shows(assert(stage:FindFirstChild("HintButton", true), "no hint"))).toBe(true)
	end, 60000)

	it("keeps the last message where a phone has room for one", function()
		mount(PHONES[1])
		say(3)
		-- As many as end over Calm.
		expect(count(rows())).toBe(2)

		ShopSteps.carry(harness, 6)
		task.wait()

		expect(count(rows())).toBe(1)
		expect(rows()["Message 3"]).never.toBeNil()
	end)
end)

describe("TopToasts with the hint of the tutorial", function()
	it("goes under it on a tablet and a PC, and back up without it", function()
		ShopSteps.pushRaw(harness, { tutorial = { step = 1, goal = "capture" } })
		for _, size in BIGGER do
			local layer = mount(size)
			say(1)
			expect(touches(pieceOf(layer, "TutorialHint"))).toBe(false)
			local under = rows()["Message 1"].AbsolutePosition.Y

			ctx.PanelControls.open("Pen")
			task.wait()
			expect(rows()["Message 1"].AbsolutePosition.Y).toBeLessThan(under)
			ctx.PanelControls.close()
		end
	end)

	it("stays at the top of a phone, where the hint is at the bottom", function()
		mount(PHONES[1])
		say(1)
		local top = rows()["Message 1"].AbsolutePosition.Y

		ShopSteps.pushRaw(harness, { tutorial = { step = 1, goal = "capture" } })
		task.wait()

		expect(rows()["Message 1"].AbsolutePosition.Y).toBeCloseTo(top, 2)
	end)
end)

describe("TopToasts in the App", function()
	it("sees the pieces of the HUD from the layer over it", function()
		ClientHarness.destroy(harness)
		jest.resetModules()
		harness = ClientHarness.new()
		local guiRoot = Instance.new("Folder")
		guiRoot.Parent = ReplicatedStorage
		harness.guiRoot = guiRoot
		ctx = ClientHarness.boot(harness)
		local App = require(UI.App)
		App.init(ctx)
		App.start()
		local stack = guiRoot:FindFirstChild("Toasts", true)
		local padding = stack and stack:FindFirstChildWhichIsA("UIPadding")
		assert(padding, "expected the stack of toasts")
		local top = padding.PaddingTop.Offset

		ShopSteps.pushRaw(harness, { tutorial = { step = 1, goal = "capture" } })
		task.wait()

		expect(padding.PaddingTop.Offset).toBeGreaterThan(top)
		guiRoot:Destroy()
	end)
end)
