--!strict
-- Tests for the room the HUD leaves to Roblox's list of players (decision D140), which starts open on a
-- PC and on a big tablet, at the top right corner: the counters are at the left edge there, and on a
-- phone, where they take that corner, the list is folded once each time.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Device = require(ReplicatedStorage.Tests.client.Device)
local ScreenStates = require(ReplicatedStorage.Tests.client.ScreenStates)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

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
-- As low as a phone, and lower.
local LOWER: Device.Screen = { size = Vector2.new(1280, 500), top = TOP, side = 0, touch = {} }
local LOWEST: Device.Screen = { size = Vector2.new(1280, 480), top = TOP, side = 0, touch = {} }

local device: Device.Device? = nil

-- What the HUD draws on `screen` for a player at their treadmill, where it shows the most at that side.
local function hudOn(screen: Device.Screen): { Device.Piece }
	jest.resetModules()
	local mounted = Device.mount(ClientHarness.new(), screen)
	device = mounted
	for _, state in ScreenStates.hud do
		if state.name == "Hud.AtTheTreadmill" then
			state.seed(mounted.harness)
		end
	end
	Device.show(mounted, screen)
	Stage.still(mounted.area)
	local pieces: { Device.Piece } = {}
	for _, piece in Device.pieces(mounted) do
		if piece.group == "Hud" then
			table.insert(pieces, piece)
		end
	end
	return pieces
end

-- The counters of the coins and of the Speed, the higher one first.
local function countersOf(pieces: { Device.Piece }): { Rect }
	local counters: { Rect } = {}
	for _, piece in pieces do
		if string.find(piece.name, "Amount$") then
			table.insert(counters, piece.rect)
		end
	end
	table.sort(counters, function(one: Rect, other: Rect)
		return one.Min.Y < other.Min.Y
	end)
	assert(#counters == 2, `expected two counters, got {#counters}`)
	return counters
end

-- The buttons and the counters of `pieces` that cover one another.
local function crossed(pieces: { Device.Piece }): { string }
	local solid: { Device.Piece } = {}
	for _, piece in pieces do
		if piece.isButton or string.find(piece.name, "Amount$") then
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

describe("The counters on a PC and on a tablet", function()
	it("stay out from under the list, which is not folded, and cover nothing", function()
		for _, screen in { Device.Screens.Desktop, LAPTOP, LOW, Device.Screens.Tablet } do
			local pieces = hudOn(screen)
			local list = screen.list or Rect.new(screen.size.X - 328, 0, screen.size.X, 212)

			for _, counter in countersOf(pieces) do
				expect(Device.shared(counter, list)).toBeNil()
			end
			expect(crossed(pieces)).toEqual({})
			expect(assert(device, "expected a device").harness.folds).toBe(0)
			assert(device, "expected a device").destroy()
			device = nil
		end
	end, 60000)
end)

describe("The counters on a phone", function()
	it("go to the corner of the list, which is folded once", function()
		for _, screen in { Device.Screens.Phone, Device.Screens.Notch } do
			local counters = countersOf(hudOn(screen))
			expect(counters[1].Min.Y).toBeLessThan(30)
			expect(counters[1].Max.X).toBeGreaterThan(screen.size.X / 2)
			expect(assert(device, "expected a device").harness.folds).toBe(1)
			assert(device, "expected a device").destroy()
			device = nil
		end
	end, 60000)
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
	it("is folded once each time the window gets as low as a phone", function()
		hudOn(Device.Screens.Desktop)

		expect(foldsThrough({ LAPTOP, LOWER, LOWEST, LAPTOP, LOWER })).toEqual({ 0, 1, 1, 1, 2 })
	end)
end)
