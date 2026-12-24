--!strict
-- Tests for the room the HUD leaves to Roblox's list of players (decision D140), which starts open on a
-- PC and on a big tablet, at the top right corner: the counters go under it where they fit, and the list
-- is folded where they do not, once each time they go to its corner.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Device = require(ReplicatedStorage.Tests.client.Device)
local HarnessInput = require(ReplicatedStorage.Tests.client.HarnessInput)
local ScreenStates = require(ReplicatedStorage.Tests.client.ScreenStates)

local afterEach = JestGlobals.afterEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local TOP = Device.Screens.Desktop.top
-- The commonest laptop, and a window of the game that somebody made low.
local LAPTOP: Device.Screen = {
	size = Vector2.new(1366, 768),
	top = TOP,
	side = 0,
	touch = {},
	list = Rect.new(1038, 0, 1366, 212),
}
local LOW: Device.Screen = { size = Vector2.new(1280, 600), top = TOP, side = 0, touch = {} }
local LOWER: Device.Screen = { size = Vector2.new(1280, 560), top = TOP, side = 0, touch = {} }

local device: Device.Device? = nil

-- What the HUD draws on `screen` for a player at their treadmill, where it shows the most at that side.
local function hudOn(screen: Device.Screen): { Device.Piece }
	jest.resetModules()
	local mounted = Device.mount(ClientHarness.new(), screen)
	device = mounted
	for _, state in ScreenStates.all do
		if state.name == "Hud.AtTheTreadmill" then
			state.seed(mounted.harness)
		end
	end
	Device.show(mounted, screen)
	local pieces: { Device.Piece } = {}
	for _, piece in Device.pieces(mounted) do
		if piece.group == "Hud" then
			table.insert(pieces, piece)
		end
	end
	return pieces
end

-- The pills of the coins and of the Speed, the higher one first.
local function pillsOf(pieces: { Device.Piece }): { Rect }
	local pills: { Rect } = {}
	for _, piece in pieces do
		if string.find(piece.name, "Pill$") then
			table.insert(pills, piece.rect)
		end
	end
	table.sort(pills, function(one: Rect, other: Rect)
		return one.Min.Y < other.Min.Y
	end)
	assert(#pills == 2, `expected two pills, got {#pills}`)
	return pills
end

-- The buttons and the pills of `pieces` that cover one another.
local function crossed(pieces: { Device.Piece }): { string }
	local solid: { Device.Piece } = {}
	for _, piece in pieces do
		if piece.isButton or string.find(piece.name, "Pill$") then
			table.insert(solid, piece)
		end
	end
	local pairs = {}
	for index, one in solid do
		for other = index + 1, #solid do
			if Device.shared(one.rect, solid[other].rect) then
				table.insert(pairs, `{one.name} and {solid[other].name}`)
			end
		end
	end
	return pairs
end

afterEach(function()
	if device then
		device.destroy()
		device = nil
	end
end)

describe("The counters on a PC", function()
	it("go under the list, and cover nothing there", function()
		for _, screen in { Device.Screens.Desktop, LAPTOP } do
			local pieces = hudOn(screen)
			local list = assert(screen.list, "expected a list")

			expect(pillsOf(pieces)[1].Min.Y).toBeGreaterThanOrEqual(list.Max.Y)
			expect(crossed(pieces)).toEqual({})
			expect(assert(device, "expected a device").harness.folds).toBe(0)
			assert(device, "expected a device").destroy()
			device = nil
		end
	end)

	it("stay in the corner of a window too low to have them under the list", function()
		local pieces = hudOn(LOW)

		expect(pillsOf(pieces)[1].Min.Y).toBeLessThan(30)
		expect(crossed(pieces)).toEqual({})
		expect(assert(device, "expected a device").harness.folds).toBe(1)
	end)
end)

describe("The counters on a touch screen", function()
	it("stay in the corner, and the list is folded once", function()
		for _, screen in { Device.Screens.Phone, Device.Screens.Tablet } do
			expect(pillsOf(hudOn(screen))[1].Min.Y).toBeLessThan(30)
			expect(assert(device, "expected a device").harness.folds).toBe(1)
			assert(device, "expected a device").destroy()
			device = nil
		end
	end)
end)

-- The tops of the two pills, the higher one first, and the left side of the drink once the player uses
-- `input`.
local function placesWith(input: Enum.PreferredInput): (number, number, number)
	local mounted = assert(device, "expected a device")
	HarnessInput.setPreferredInput(mounted.harness, input)
	local pieces: { Device.Piece } = {}
	for _, piece in Device.pieces(mounted) do
		if piece.group == "Hud" then
			table.insert(pieces, piece)
		end
	end
	local drink = mounted.area:FindFirstChild("EnergyDrinkButton", true)
	assert(drink and drink:IsA("GuiObject"), "expected the drink")
	local pills = pillsOf(pieces)
	return pills[1].Min.Y, pills[2].Min.Y, drink.AbsolutePosition.X
end

describe("The counters when the player changes device", function()
	it(
		"go to the corner with a finger and back under the list with a mouse, and so does the drink",
		function()
			hudOn(Device.Screens.Desktop)
			local mounted = assert(device, "expected a device")

			local cornerTop, cornerSecond, cornerLeft = placesWith(Enum.PreferredInput.Touch)
			expect(mounted.harness.folds).toBe(1)
			local listTop, listSecond, besideLeft = placesWith(Enum.PreferredInput.KeyboardAndMouse)

			expect(cornerTop).toBeLessThan(30)
			expect(listTop).toBeGreaterThan(100)
			-- The lower pill moves as far as the higher one.
			expect(listSecond - listTop).toBeCloseTo(cornerSecond - cornerTop, 0)
			expect(besideLeft).toBeLessThan(cornerLeft)
			expect(mounted.harness.folds).toBe(1)
		end
	)

	it("have the list folded again each time the player goes back to a finger", function()
		hudOn(Device.Screens.Desktop)
		local mounted = assert(device, "expected a device")

		for expected = 1, 2 do
			placesWith(Enum.PreferredInput.Touch)
			expect(mounted.harness.folds).toBe(expected)
			placesWith(Enum.PreferredInput.KeyboardAndMouse)
		end
	end)
end)

-- How many times the list was folded in all once the window has each of `screens`, one after another.
local function foldsThrough(screens: { Device.Screen }): { number }
	local mounted = assert(device, "expected a device")
	local folds = {}
	for _, screen in screens do
		Device.show(mounted, screen)
		table.insert(folds, mounted.harness.folds)
	end
	return folds
end

describe("The list of players when the window changes size", function()
	it("is not folded again in a window that was low already", function()
		hudOn(LOW)

		expect(foldsThrough({ LOWER, LOW })).toEqual({ 1, 1 })
	end)

	it("is folded once each time the window gets too low for the counters", function()
		hudOn(Device.Screens.Desktop)

		expect(foldsThrough({ LAPTOP, LOW, LOWER, LAPTOP, LOW })).toEqual({ 0, 1, 1, 1, 2 })
	end)
end)
