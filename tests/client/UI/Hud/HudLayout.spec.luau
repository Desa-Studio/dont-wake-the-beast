--!strict
-- Tests for HudLayout: on a phone the HUD folds, and none of the pieces that show at the same time
-- covers another or leaves the layer.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Trove = require(ReplicatedStorage.Packages.Trove)
local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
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
-- The smallest phone, 640 x 360 with the strip of the gestures of Android.
local SMALL_PHONE = Vector2.new(800, 350)
local TABLET = Vector2.new(1050, 727)
local PC = Vector2.new(1627, 866)
-- Milliseconds a test may take to mount the whole HUD once per scene.
local MOUNT_TIMEOUT = 20000
local LAYERS: { [string]: Vector2 } = {
	["the smallest phone"] = SMALL_PHONE,
	["a phone"] = PHONE,
	["a tablet"] = TABLET,
	["a PC"] = PC,
}
table.freeze(LAYERS)
-- Where Roblox draws its thumbstick and its jump button on each touch layer, measured in Studio. The
-- buttons of a tablet find the jump button by themselves, and only with touch as the preferred
-- input, which a test cannot set: CaptureButton.spec covers that.
local TOUCH: { [Vector2]: { Rect } } = {
	[PHONE] = { Rect.new(36, 279, 129, 371), Rect.new(714, 282, 801, 370) },
	[SMALL_PHONE] = { Rect.new(36, 234, 129, 326), Rect.new(682, 237, 769, 325) },
	[TABLET] = { Rect.new(59, 536, 210, 688) },
}
-- A thumb rests around the thumbstick, not only on its picture: Roblox starts a drag anywhere near
-- it, but not on a button. This many times its size, over it and at its right, stays free of what
-- the HUD puts there now and then (R001-T070 lost its drags on Park cart).
local THUMB_REACH = 0.9
local PLOT_1 = WorldLayout.plot(1).origin
local HOME = Vector3.new(PLOT_1.x, 3, PLOT_1.z)
local GATE = WorldLayout.gate("Swamp")
local TREADMILL = WorldLayout.plot(1).treadmill
local AT_THE_TREADMILL = Vector3.new(TREADMILL.x, 3, TREADMILL.z)
local PARKED = WorldLayout.plot(1).cart
local BY_THE_CART = Vector3.new(PARKED.x + 5, 3, PARKED.z)
-- Where ClientHarness puts its beasts, far from every plot.
local IN_THE_WILD = Vector3.new(3000, 3, 3000)
local AT_THE_BARRIER = Vector3.new(0, 3, GATE.center.z + GATE.size.z / 2 + 18)
local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local built: { ClientContext.ScreenHandle }
-- What the place of the sentences follows.
local trove: Packages.Trove

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	built = {}
	trove = Trove.new()
end)

local function unmount()
	for _, screen in built do
		screen.destroy()
	end
	built = {}
end

afterEach(function()
	trove:Destroy()
	unmount()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- What a player sees: where they stand, the state the server sent and how many pieces are drawn.
type Scene = {
	place: Vector3,
	values: { [string]: unknown },
	pieces: number,
	-- How many on a phone, where it is another number.
	onPhone: number?,
	-- Whether a sleeping beast is in reach and the player holds Capture.
	capturing: boolean?,
}

-- `count` beasts carried in the biggest cart, or a parked cart and nothing, and `more` on top.
local function tripState(count: number, more: { [string]: unknown }?): { [string]: unknown }
	local cargo = {}
	for index = 1, count do
		local bar = { id = `b{index}`, species = "meadow_common", value = 90, at = 1000, rate = 0 }
		table.insert(cargo, bar)
	end
	local cage = { value = 100, at = 1000, rate = 0 }
	local mode = if count > 0 then "out" else "parked"
	local cart = { index = 5, slots = 6, mode = mode, cage = cage, cageMax = 300 }
	local values: { [string]: unknown } = { plot = 1, trip = cargo, calmCharges = 2, cart = cart }
	for key, value in more or {} do
		values[key] = value
	end
	return values
end

-- Without cargo, the three buttons and the two counters: 5. With it, none of them: Sprint, Calm, its sleep bars and the cage;
-- and Park cart at home or the hint in front of the barrier. At the treadmill, Train and the Energy
-- Drink, whose caption counts too. In the wild, with a Calm and a drink running, the bar of the Calm, the
-- time of the drink, and Capture with its bar. The sleep bars of a big cart are one on a phone. At home a phone has three buttons at most: that of the cart
-- or Train instead of the index, and no drink before the training.
local SCENES: { Scene } = {
	{ place = HOME, values = tripState(6), pieces = 10, onPhone = 5 },
	{ place = AT_THE_BARRIER, values = tripState(6), pieces = 10, onPhone = 5 },
	{ place = AT_THE_TREADMILL, values = tripState(0), pieces = 8, onPhone = 5 },
	{
		place = HOME,
		values = tripState(6, { calm = { endsAt = 1002 } }),
		pieces = 11,
		onPhone = 6,
	},
	{
		place = IN_THE_WILD,
		values = tripState(5, { calm = { endsAt = 1002 }, drinkUntil = 1200 }),
		pieces = 12,
		onPhone = 8,
		capturing = true,
	},
	{ place = BY_THE_CART, values = tripState(0), pieces = 6, onPhone = 5 },
	{ place = HOME, values = tripState(0), pieces = 5 },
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
	-- A Calm and a drink of the scene before are over.
	listener({ values = {}, cleared = { "calm", "drinkUntil" } })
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
		require(UI.Hud.CaptureButton).build(layer, ctx),
	}
	if scene.capturing then
		ClientHarness.beast(harness, "Sleeping", Vector3.new(3, 0, 0))
		ClientHarness.check(harness)
		-- Reason: the context types this signal as one that is only listened to.
		local progress = ctx.Carry.CaptureProgress :: any
		progress:Fire(0.5)
	else
		harness.serverRoot:ClearAllChildren()
		ClientHarness.check(harness)
	end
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
			or piece.Name == "Amount"
			or piece.Name == "Caption"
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

-- The place on `layer` of what the game says, as one more piece.
local function speech(layer: Frame): Frame
	local HudLayout = require(UI.Hud.HudLayout)
	local place = Instance.new("Frame")
	place.Name = "Speech"
	HudLayout.followSpeech(place, layer, ctx, require(UI.Theme).Hud.Speech.Size, trove)
	place.Parent = layer
	task.wait()
	return place
end

-- `piece` and the screen or the row it belongs to.
local function nameOf(piece: Instance): string
	return if piece.Parent then `{piece.Parent.Name}.{piece.Name}` else piece.Name
end

-- What is wrong on `layer`: pieces that leave it and pairs that cover each other.
local function problems(layer: Frame, size: Vector2): { string }
	local found, pieces = {}, drawn(layer)
	for _, control in touchControls(layer, size) do
		table.insert(pieces, control)
	end
	table.insert(pieces, speech(layer))
	local min, max = layer.AbsolutePosition, layer.AbsolutePosition + layer.AbsoluteSize
	for index, piece in pieces do
		local from, to = piece.AbsolutePosition, piece.AbsolutePosition + piece.AbsoluteSize
		if from.X < min.X or from.Y < min.Y or to.X > max.X or to.Y > max.Y then
			table.insert(found, `{nameOf(piece)} leaves the layer`)
		end
		for other = index + 1, #pieces do
			local start = pieces[other].AbsolutePosition
			local stop = start + pieces[other].AbsoluteSize
			if from.X < stop.X and start.X < to.X and from.Y < stop.Y and start.Y < to.Y then
				table.insert(found, `{nameOf(piece)} covers {nameOf(pieces[other])}`)
			end
		end
	end
	return found
end

describe("HudLayout", function()
	for name, size in LAYERS do
		it(`keeps the HUD apart and inside the screen on {name}`, function()
			local wrong: { string } = {}
			for index, scene in SCENES do
				local layer = mountOn(size, scene)

				local isPhone = require(UI.Hud.HudLayout).isCompact(layer)
				local pieces = if isPhone then scene.onPhone or scene.pieces else scene.pieces
				if #drawn(layer) ~= pieces then
					table.insert(wrong, `scene {index}: {#drawn(layer)} pieces, not {pieces}`)
				end
				Stage.rest(layer)
				for _, problem in problems(layer, size) do
					table.insert(wrong, `scene {index}: {problem}`)
				end
			end

			expect(table.concat(wrong, " | ")).toBe("")
		end, MOUNT_TIMEOUT)
	end

	it("leaves the resting thumb free at home, at the barrier and at the treadmill", function()
		local wrong: { string } = {}
		for size, areas in TOUCH do
			local stick = areas[1]
			local right = stick.Max.X + THUMB_REACH * stick.Width
			local top = stick.Min.Y - THUMB_REACH * stick.Height
			for _, index in { 1, 2, 3, 6 } do
				local layer = mountOn(size, SCENES[index])
				Stage.rest(layer)
				for _, piece in drawn(layer) do
					local from = piece.AbsolutePosition - layer.AbsolutePosition
					if from.X < right and from.Y + piece.AbsoluteSize.Y > top then
						table.insert(wrong, `scene {index} on {size}: {nameOf(piece)}`)
					end
				end
			end
		end

		expect(table.concat(wrong, " | ")).toBe("")
	end, MOUNT_TIMEOUT)
end)

describe("The HUD at home", function()
	it("shows three buttons and two counters, each large enough for a finger", function()
		for _, size in LAYERS do
			local layer = mountOn(size, SCENES[7])
			Stage.rest(layer)
			local buttons, counters = 0, 0
			for _, piece in drawn(layer) do
				if piece:IsA("GuiButton") then
					buttons += 1
					-- At the smallest scale of App, 44 real px.
					expect(math.min(piece.AbsoluteSize.X, piece.AbsoluteSize.Y) * 0.8).toBeGreaterThanOrEqual(
						44
					)
				elseif piece.Name == "Amount" then
					counters += 1
				end
			end
			expect({ buttons, counters }).toEqual({ 3, 2 })
		end
	end, MOUNT_TIMEOUT)
end)

describe("HudLayout.isCompact", function()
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
