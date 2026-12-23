--!strict
-- Tests for TutorialHint: the short sentence of the step of the tutorial in course (decision D90).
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
local TEXTS: { [string]: string } = {
	capture = "Hold Capture next to the sleeping beast!",
	deliver = "Carry it home before it wakes up!",
	collect = "Step on the plate to grab your coins!",
	train = "Hop on your treadmill to get faster!",
	rare = "You're faster now! Go get a Snorehorn!",
	bring = "Bar low? Stop and press Calm!",
	upgrade = "Open Upgrades and buy one!",
}
table.freeze(TEXTS)
local REFILL = "Out of Calm! Go home to refill it."
local GOODBYE = "You're ready! Fill that pen!"
-- The HUD layer in its own px: a phone of 667 x 375, the smallest one, one of 844 x 390 with margins,
-- a tablet of 1024 x 768 and a PC of 1920 x 1080.
local SIZES = table.freeze({
	Vector2.new(832, 395),
	Vector2.new(800, 377),
	Vector2.new(937, 414),
	Vector2.new(1050, 727),
	Vector2.new(1627, 866),
})

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local layer: Frame
local built: { ClientContext.ScreenHandle }
-- Every toast shown, as "tone text".
local toasts: { string }

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	-- TEXTS name the buttons, which is what a finger presses.
	harness.preferredInput = Enum.PreferredInput.Touch
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	built = {}
	toasts = {}
	jest.spyOn(require(UI.Primitives.Toast), "show")
		.mockImplementation(function(text: string, tone: string)
			table.insert(toasts, `{tone} {text}`)
		end)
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

-- The hint on a layer of `size`, with the pieces of the HUD it shares the top with.
local function mount(size: Vector2?): Frame
	unmount()
	local px = size or SIZES[1]
	layer = Instance.new("Frame")
	layer.Size = UDim2.fromOffset(px.X, px.Y)
	layer.Parent = stage
	built = {
		require(UI.Hud.PanelButtons).build(layer, ctx),
		require(UI.Hud.CoinsCounter).build(layer, ctx),
		require(UI.Hud.SpeedCounter).build(layer, ctx),
		require(UI.Hud.SleepBar).build(layer, ctx),
		require(UI.Hud.BarrierHint).build(layer, ctx),
		require(UI.Hud.ShopButton).build(layer, ctx),
		require(UI.Hud.SprintButton).build(layer, ctx),
		require(UI.Hud.CalmButton).build(layer, ctx),
		require(UI.Hud.TreadmillPrompt).build(layer, ctx),
		require(UI.Hud.Announcement).build(layer, ctx),
		require(UI.Hud.CaptureButton).build(layer, ctx),
		require(UI.Hud.CartHud).build(layer, ctx),
		require(UI.Hud.SecondChanceButton).build(layer, ctx),
		require(UI.Hud.TutorialHint).build(layer, ctx),
	}
	task.wait()
	task.wait()
	local root = layer:FindFirstChild("TutorialHint")
	assert(root and root:IsA("Frame"), "expected the hint")
	return root
end

local function push(goal: string, step: number?)
	ShopSteps.pushRaw(harness, { tutorial = { step = step or 1, goal = goal } })
end

describe("TutorialHint", function()
	it("has a text for every goal", function()
		local root = mount()
		expect(root.Visible).toBe(false)
		for goal, text in TEXTS do
			push(goal)

			expect(root.Visible).toBe(true)
			expect(Probe.shows(root, text)).toBe(true)
		end
	end)

	it("sends a player without Calm home to refill it, and only then", function()
		local root = mount()
		ShopSteps.pushRaw(harness, { calmCharges = 0 })
		push("rare", 5)
		-- The charges of this player are not known until the server sends some: 0 counts once it did.
		expect(Probe.shows(root, REFILL)).toBe(true)

		ShopSteps.pushRaw(harness, { calmCharges = 2 })
		expect(Probe.shows(root, TEXTS.rare)).toBe(true)

		ShopSteps.pushRaw(harness, { calmCharges = 0 })
		expect(Probe.shows(root, REFILL)).toBe(true)
		push("capture")
		expect(Probe.shows(root, TEXTS.capture)).toBe(true)
	end)
end)

describe("TutorialHint without a finger", function()
	it("names the key of the device in use, and changes with it", function()
		local root = mount()
		push("capture")
		ClientHarness.setPreferredInput(harness, Enum.PreferredInput.KeyboardAndMouse)
		expect(Probe.shows(root, "Hold E next to the sleeping beast!")).toBe(true)

		ClientHarness.setPreferredInput(harness, Enum.PreferredInput.Gamepad)
		expect(Probe.shows(root, "Hold X next to the sleeping beast!")).toBe(true)
		push("bring", 5)
		expect(Probe.shows(root, "Bar low? Stop and press Y!")).toBe(true)

		ClientHarness.setPreferredInput(harness, Enum.PreferredInput.Touch)
		expect(Probe.shows(root, TEXTS.bring)).toBe(true)
	end)
end)

describe("TutorialHint standing aside", function()
	it("hides behind a panel and an escape window", function()
		local root = mount()
		push("capture")

		ctx.PanelControls.open("Pen")
		expect(root.Visible).toBe(false)
		ctx.PanelControls.close()
		expect(root.Visible).toBe(true)

		local window = { openedAt = 1000, endsAt = 1005, requested = false }
		ShopSteps.pushRaw(harness, { escape = window })
		task.wait()
		expect(root.Visible).toBe(false)
		ShopSteps.pushRaw(harness, {}, { "escape" })
		expect(Stage.waitFor(function()
			return root.Visible
		end)).toBe(true)
	end)

	it("gives its place on a phone to the banner of a Legendary", function()
		push("capture")
		for _, size in { SIZES[1], SIZES[4] } do
			local root = mount(size)
			local banner = layer:FindFirstChild("Announcement")
			assert(banner and banner:IsA("GuiObject"), "expected the banner")

			banner.Visible = true
			task.wait()
			expect(root.Visible).toBe(size ~= SIZES[1])
			banner.Visible = false
			task.wait()
			expect(root.Visible).toBe(true)
		end
	end)

	it("says goodbye when the tutorial ends", function()
		local root = mount()
		-- A player who did it long ago hears nothing.
		ShopSteps.pushRaw(harness, {}, { "tutorial" })
		expect(toasts).toEqual({})

		push("upgrade", 6)
		ShopSteps.pushRaw(harness, {}, { "tutorial" })

		expect(root.Visible).toBe(false)
		expect(toasts).toEqual({ `good {GOODBYE}` })
	end)
end)

describe("TutorialHint and the Upgrades button", function()
	it("rings it while that is the goal and nothing covers it", function()
		mount()
		push("capture")
		local ring = layer:FindFirstChild("TutorialRing", true)
		assert(ring and ring:IsA("GuiObject"), "expected a ring round the button")
		expect(ring.Visible).toBe(false)

		push("upgrade", 6)
		expect(ring.Parent and ring.Parent.Name).toBe("UpgradesButton")
		expect(ring.Visible).toBe(true)

		ctx.PanelControls.open("Upgrades")
		expect(ring.Visible).toBe(false)
		ctx.PanelControls.close()
		push("collect", 6)
		expect(ring.Visible).toBe(false)
	end)

	it("only says it where there is no such button", function()
		unmount()
		layer = Instance.new("Frame")
		layer.Parent = stage
		built = { require(UI.Hud.TutorialHint).build(layer, ctx) }

		push("upgrade", 6)

		expect(Probe.shows(layer, TEXTS.upgrade)).toBe(true)
	end)
end)

-- Whether `piece` and everything over it up to the layer is visible.
local function isShown(piece: Instance): boolean
	local current: Instance? = piece
	while current and current ~= layer and current:IsA("GuiObject") and current.Visible do
		current = current.Parent
	end
	return current == layer
end

-- The pieces the hint would cover: what is pressed, the bars, the pills and their icons. Writes in
-- `seen` the screen of each piece it looked at.
local function covered(root: Frame, seen: { [string]: boolean }): { string }
	local found = {}
	local from, to = root.AbsolutePosition, root.AbsolutePosition + root.AbsoluteSize
	for _, piece in layer:GetDescendants() do
		local counts = piece:IsA("GuiButton")
			or piece.Name == "ProgressBar"
			or piece.Name == "Pill"
			or string.find(piece.Name, "Icon$") ~= nil
		if counts and piece:IsA("GuiObject") and not piece:IsDescendantOf(root) then
			local start = piece.AbsolutePosition
			local stop = start + piece.AbsoluteSize
			local shown = isShown(piece)
			if shown then
				seen[string.split(piece:GetFullName(), ".")[4]] = true
			end
			if
				shown
				and from.X < stop.X
				and start.X < to.X
				and from.Y < stop.Y
				and start.Y < to.Y
			then
				table.insert(found, piece:GetFullName())
			end
		end
	end
	return found
end

-- Far from everything, near a barrier and on the own treadmill, for a player with a cart out.
local function placesOf(): { Vector3 }
	local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
	local gate, home = WorldLayout.gate("Swamp"), WorldLayout.plot(1).treadmill
	local cage = { value = 200, at = 1000, rate = 0 }
	local cart = { index = 5, slots = 6, mode = "out", cage = cage, cageMax = 300 }
	ShopSteps.pushRaw(harness, { plot = 1, cart = cart })
	return {
		harness.here,
		Vector3.new(0, 3, gate.center.z + gate.size.z / 2 + 18),
		Vector3.new(home.x, 3, home.z),
	}
end

describe("TutorialHint in the HUD", function()
	it("leaves the top of a phone, where the arrow is, free", function()
		push("capture")
		for _, size in SIZES do
			local root = mount(size)
			local middle = root.AbsolutePosition.Y
				+ root.AbsoluteSize.Y / 2
				- layer.AbsolutePosition.Y

			expect(middle > size.Y / 2).toBe(size.Y < 560)
		end
	end)

	it(
		"covers no other piece at any size, wherever the player is and whatever they carry",
		function()
			local places = placesOf()
			local beast = { id = "b1", species = "meadow_common", value = 90, at = 1000, rate = 0 }
			ClientHarness.beast(harness, "Sleeping", Vector3.new(3, 0, 0))
			push("capture")
			local wrong, seen = {}, {}
			for _, size in SIZES do
				for _, trip in { {}, { beast } } do
					ShopSteps.pushRaw(harness, { trip = trip })
					for index, place in places do
						harness.ownPosition = place
						ClientHarness.check(harness)
						local root = mount(size)
						Stage.rest(layer)
						for _, name in covered(root, seen) do
							table.insert(wrong, `{size} {#trip} {index}: {name}`)
						end
					end
				end
			end

			expect(table.concat(wrong, " | ")).toBe("")
			-- None of them was hidden all along.
			for _, name in
				{ "CaptureButton", "CartHud", "TreadmillPrompt", "BarrierHint", "SleepBar" }
			do
				expect(`{name} {seen[name]}`).toBe(`{name} true`)
			end
		end,
		60000
	)
end)
