--!strict
-- Tests for HudLayout: on a phone the HUD folds, and none of the pieces that show at the same time
-- covers another or leaves the layer.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
-- The layer of the HUD, in its own px, on an iPhone 7 (667 x 375 less the top bar, at 0.8), on an
-- iPad of 1024 x 768 and on a PC of 1920 x 1080.
local PHONE = Vector2.new(832, 395)
local TABLET = Vector2.new(1050, 727)
local PC = Vector2.new(1627, 866)
-- The banner of a Legendary (UI/Hud/Announcement, R001-T067) with its halo: centered, this far off
-- the bottom edge. Nothing else goes there.
local BANNER = Vector2.new(458, 106)
local BANNER_BOTTOM = 7
-- Where Roblox draws its thumbstick and its jump button on each touch layer, measured in Studio. The
-- buttons of a tablet find the jump button by themselves, and only with touch as the preferred
-- input, which a test cannot set: CaptureButton.spec covers that.
local TOUCH: { [Vector2]: { Rect } } = {
	[PHONE] = { Rect.new(36, 279, 129, 371), Rect.new(714, 282, 801, 370) },
	[TABLET] = { Rect.new(59, 536, 210, 688) },
}
local PLOT_1 = WorldLayout.plot(1).origin
local HOME = Vector3.new(PLOT_1.x, 3, PLOT_1.z)
local GATE = WorldLayout.gate("Swamp")
local TREADMILL = WorldLayout.plot(1).treadmill
local AT_THE_TREADMILL = Vector3.new(TREADMILL.x, 3, TREADMILL.z)
local AT_THE_BARRIER = Vector3.new(0, 3, GATE.center.z + GATE.size.z / 2 + 18)
local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local built: { ClientContext.ScreenHandle }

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

-- What a player sees: where they stand, the state the server sent and how many pieces are drawn.
type Scene = { place: Vector3, values: { [string]: unknown }, pieces: number }

-- Four beasts carried in the cart, or a parked cart and nothing.
local function tripState(carrying: boolean): { [string]: unknown }
	local cargo = {}
	for index = 1, if carrying then 4 else 0 do
		local bar = { id = `b{index}`, species = "meadow_common", value = 90, at = 1000, rate = 0 }
		table.insert(cargo, bar)
	end
	local cage = { value = 100, at = 1000, rate = 0 }
	local mode = if carrying then "out" else "parked"
	local cart = { index = 3, slots = 4, mode = mode, cage = cage, cageMax = 200 }
	return { plot = 1, trip = cargo, calmCharges = 2, cart = cart }
end

-- Always four panels, Sprint, Calm and two counters. With cargo, four sleep bars and the cage; and
-- Park cart at home or the hint in front of the barrier. At the treadmill, Take cart, Train and the
-- Energy Drink.
local SCENES: { Scene } = {
	{ place = HOME, values = tripState(true), pieces = 14 },
	{ place = AT_THE_BARRIER, values = tripState(true), pieces = 14 },
	{ place = AT_THE_TREADMILL, values = tripState(false), pieces = 11 },
}

-- The HUD on a layer of `size` during `scene`.
local function mountOn(size: Vector2, scene: Scene): Frame
	unmount()
	local layer = Instance.new("Frame")
	layer.Size = UDim2.fromOffset(size.X, size.Y)
	layer.Parent = stage
	task.wait()
	harness.ownPosition = scene.place
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	listener({ values = scene.values, cleared = {} })
	built = {
		require(UI.Hud.PanelButtons).build(layer, ctx),
		require(UI.Hud.CartHud).build(layer, ctx),
		require(UI.Hud.SleepBar).build(layer, ctx),
		require(UI.Hud.CoinsCounter).build(layer, ctx),
		require(UI.Hud.SpeedCounter).build(layer, ctx),
		require(UI.Hud.SprintButton).build(layer, ctx),
		require(UI.Hud.CalmButton).build(layer, ctx),
		require(UI.Hud.BarrierHint).build(layer, ctx),
		require(UI.Hud.TreadmillPrompt).build(layer, ctx),
		require(UI.Hud.EnergyDrinkButton).build(layer, ctx),
	}
	-- One wait for the resize the pieces follow, another for the engine to lay them out.
	task.wait()
	task.wait()
	return layer
end

-- The buttons, bars and pills on `layer` that are drawn.
local function drawn(layer: Frame): { GuiObject }
	local found: { GuiObject } = {}
	for _, piece in layer:GetDescendants() do
		local isPiece = piece:IsA("GuiButton")
			or piece.Name == "ProgressBar"
			or piece.Name == "Pill"
		if isPiece and piece:IsA("GuiObject") then
			local current: Instance? = piece
			while current and current ~= layer and (current :: any).Visible do
				current = current.Parent
			end
			if current == layer then
				table.insert(found, piece)
			end
		end
	end
	return found
end

-- The controls Roblox draws over a touch `layer` of `size`, as more pieces.
local function touchControls(layer: Frame, size: Vector2): { Frame }
	local controls = {}
	for index, area in TOUCH[size] or {} do
		local control = Instance.new("Frame")
		control.Name = `TouchControl{index}`
		control.Position = UDim2.fromOffset(area.Min.X, area.Min.Y)
		control.Size = UDim2.fromOffset(area.Width, area.Height)
		control.Parent = layer
		table.insert(controls, control)
	end
	return controls
end

-- The place of the banner on `layer`, as one more piece.
local function banner(layer: Frame): Frame
	local place = Instance.new("Frame")
	place.Name = "Banner"
	place.AnchorPoint = Vector2.new(0.5, 1)
	place.Position = UDim2.new(0.5, 0, 1, -BANNER_BOTTOM)
	place.Size = UDim2.fromOffset(BANNER.X, BANNER.Y)
	place.Parent = layer
	task.wait()
	return place
end

-- What is wrong on `layer`: pieces that leave it and pairs that cover each other.
local function problems(layer: Frame, size: Vector2): { string }
	local found, pieces = {}, drawn(layer)
	for _, control in touchControls(layer, size) do
		table.insert(pieces, control)
	end
	table.insert(pieces, banner(layer))
	local min, max = layer.AbsolutePosition, layer.AbsolutePosition + layer.AbsoluteSize
	for index, piece in pieces do
		local from, to = piece.AbsolutePosition, piece.AbsolutePosition + piece.AbsoluteSize
		if from.X < min.X or from.Y < min.Y or to.X > max.X or to.Y > max.Y then
			table.insert(found, `{piece:GetFullName()} leaves the layer`)
		end
		for other = index + 1, #pieces do
			local start = pieces[other].AbsolutePosition
			local stop = start + pieces[other].AbsoluteSize
			if from.X < stop.X and start.X < to.X and from.Y < stop.Y and start.Y < to.Y then
				table.insert(found, `{piece:GetFullName()} covers {pieces[other]:GetFullName()}`)
			end
		end
	end
	return found
end

describe("HudLayout", function()
	it("keeps the HUD apart and inside the screen on a phone, a tablet and a PC", function()
		for _, size in { PHONE, TABLET, PC } do
			for _, scene in SCENES do
				local layer = mountOn(size, scene)

				expect(#drawn(layer)).toBe(scene.pieces)
				expect(table.concat(problems(layer, size), "\n")).toBe("")
			end
		end
	end)

	it("folds only a layer as low as a phone's", function()
		local HudLayout = require(UI.Hud.HudLayout)
		local folded = {}
		for _, size in { PHONE, TABLET, PC, Vector2.zero } do
			local layer = Instance.new("Frame")
			layer.Size = UDim2.fromOffset(size.X, size.Y)
			layer.Parent = stage
			task.wait()
			table.insert(folded, HudLayout.isCompact(layer))
		end

		expect(folded).toEqual({ true, false, false, false })
	end)
end)
