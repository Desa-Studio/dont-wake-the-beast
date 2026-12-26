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
local HOLD = "Hold the Capture button!"
local TEXTS: { [string]: string } = {
	-- With no beast to go to, nor any in reach.
	capture = "Find a sleeping beast!",
	deliver = "Carry it home before it wakes!",
	collect = "Step on the gold plate!",
	train = "Hop on your treadmill!",
	uncommon = "Now catch a Dandy Dozer!",
	rare = "Now catch a Snorehorn!",
	bring = "Bar low? Stop, press Calm!",
	upgrade = "Step on the Upgrades circle!",
	golden = "Lucky! Go get the golden one!",
}
table.freeze(TEXTS)
local REFILL = "Out of Calm! Go home!"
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

	it("says each in six words at most and without a panel", function()
		local root = mount()
		for goal, text in TEXTS do
			push(goal)
			expect(#string.split(text, " ")).toBeLessThanOrEqual(6)
		end
		for _, piece in root:GetDescendants() do
			if piece:IsA("GuiObject") then
				expect(piece.BackgroundTransparency).toBe(1)
			end
		end
	end)
end)

describe("TutorialHint on the way to the first beast", function()
	it("says to follow the arrows, and what to press once it is close", function()
		local root = mount()
		local here = assert(harness.ownPosition, "expected a player")
		local at = { x = here.X + 150, z = here.Z }
		ShopSteps.pushRaw(harness, { tutorial = { step = 1, goal = "capture", at = at } })
		expect(Probe.shows(root, "Follow the arrows to a beast!")).toBe(true)

		-- Near it, but not so near that the button is there: nobody is sent to one they do not see.
		harness.ownPosition = here + Vector3.new(130, 0, 0)
		ClientHarness.advance(harness, 0.3)
		expect(Probe.shows(root, "Follow the arrows to a beast!")).toBe(true)

		jest.spyOn(ctx.Carry, "canCapture").mockReturnValue(true)
		ClientHarness.advance(harness, 0.3)
		expect(Probe.shows(root, HOLD)).toBe(true)

		-- The beast comes a moment before the next step: the arrows to one are not for who has it.
		jest.spyOn(ctx.Carry, "canCapture").mockReturnValue(false)
		local bar = { id = "b1", species = "meadow_common", value = 90, at = 1000, rate = 0 }
		ShopSteps.pushRaw(harness, { trip = { bar } })
		ClientHarness.advance(harness, 0.3)
		expect(Probe.shows(root, HOLD)).toBe(true)
	end)

	it("names the key as soon as the beast is in sight, for who has one", function()
		local root = mount()
		ClientHarness.setPreferredInput(harness, Enum.PreferredInput.KeyboardAndMouse)
		local here = assert(harness.ownPosition, "expected a player")
		local at = { x = here.X + 20, z = here.Z }
		ShopSteps.pushRaw(harness, { tutorial = { step = 1, goal = "capture", at = at } })
		expect(Probe.shows(root, "Hold E by the beast!")).toBe(true)
	end)
end)

describe("TutorialHint and its room", function()
	it("says it in one line on the smallest phone", function()
		local root = mount()
		-- Its room between the menu and the counters there.
		root.Size = UDim2.fromOffset(300, root.Size.Y.Offset)
		for goal, text in TEXTS do
			push(goal)
			Stage.rest(layer)
			local letters = root:FindFirstChild("Text", true)
			assert(letters and letters:IsA("TextLabel"), "expected the letters of the sentence")
			-- Two lines are half as wide and twice as tall: a quarter of this.
			local wide = letters.TextBounds.X / letters.TextBounds.Y / #letters.Text
			expect(`{text} {wide > 0.3}`).toBe(`{text} true`)
		end
	end)

	it("stays in its place when it pulses", function()
		local root = mount()
		push("bring", 5)
		Stage.rest(layer)
		local body = root:FindFirstChild("Body", true)
		assert(body and body:IsA("Frame"), "expected the body of the sentence")
		local most = 1 + require(UI.Theme).Motion.Pulse.Scale

		expect(body.Size.X.Scale * most).toBeLessThanOrEqual(1.0001)
	end)
end)

describe("TutorialHint without Calm", function()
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

	it("asks for no Calm from who spent them on the way", function()
		local root = mount()
		ShopSteps.pushRaw(harness, { calmCharges = 1 })
		push("bring", 5)
		expect(Probe.shows(root, TEXTS.bring)).toBe(true)
		ShopSteps.pushRaw(harness, { calmCharges = 0 })
		ClientHarness.advance(harness, 1)
		expect(Probe.shows(root, REFILL)).toBe(true)
	end)
end)

describe("TutorialHint without a finger", function()
	it("names the key of the device in use, and changes with it", function()
		local root = mount()
		push("capture")
		ClientHarness.setPreferredInput(harness, Enum.PreferredInput.KeyboardAndMouse)
		expect(Probe.shows(root, "Hold E by the beast!")).toBe(true)

		ClientHarness.setPreferredInput(harness, Enum.PreferredInput.Gamepad)
		expect(Probe.shows(root, "Hold X by the beast!")).toBe(true)
		push("bring", 5)
		expect(Probe.shows(root, "Bar low? Stop, press Y!")).toBe(true)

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

	it("keeps its place when a Legendary appears", function()
		push("train", 4)
		for _, size in { SIZES[1], SIZES[4] } do
			local root = mount(size)
			ShopSteps.pushRaw(harness, { pen = {} })
			ClientHarness.check(harness)
			local view = { species = "meadow_legendary", biome = "Meadow" }
			ShopSteps.pushRaw(harness, { legendary = view })
			ClientHarness.advance(harness, 0.3)
			local banner = layer:FindFirstChild("Announcement") :: GuiObject
			expect({ root.Visible, banner.Visible }).toEqual({ true, false })
			ShopSteps.pushRaw(harness, {}, { "legendary" })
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
			or piece.Name == "Amount"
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
	it("stays over the character, who is in the middle of the screen", function()
		push("capture")
		for _, size in SIZES do
			local root = mount(size)
			Stage.still(layer)
			local bottom = root.AbsolutePosition.Y + root.AbsoluteSize.Y - layer.AbsolutePosition.Y

			expect(bottom).toBeLessThan(size.Y * 0.3)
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
