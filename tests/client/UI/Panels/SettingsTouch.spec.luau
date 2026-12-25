--!strict
-- Tests for SettingsPanel on the smallest phone: a finger that aims at one control does not hit the
-- next one (criterion 3 of decision D106). Layouts checks their size.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Device = require(ReplicatedStorage.Tests.client.Device)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- Real px between two controls.
local MIN_GAP = 8
-- Longer than the window takes to come in, in the time of the tweens.
local SETTLE_SECONDS = 0.45
-- The three switches, the three choices and the button that closes.
local CONTROLS = 7

local device: Device.Device

beforeEach(function()
	jest.resetModules()
	device = Device.mount(ClientHarness.new(), Device.Screens.Phone)
	device.ctx.PanelControls.open("Settings")
	Stage.playOut(SETTLE_SECONDS)
end)

afterEach(function()
	device.destroy()
end)

-- How far `one` is from `other`, along the side on which they are apart.
local function between(one: Rect, other: Rect): number
	return math.max(
		one.Min.X - other.Max.X,
		other.Min.X - one.Max.X,
		one.Min.Y - other.Max.Y,
		other.Min.Y - one.Max.Y
	)
end

describe("SettingsPanel under a finger", function()
	it("keeps 8 real px between its controls on a phone", function()
		local buttons: { Device.Piece } = {}
		for _, piece in Device.pieces(device) do
			if piece.isButton and piece.group == "Window" then
				table.insert(buttons, piece)
			end
		end
		expect(#buttons).toBe(CONTROLS)

		local close: { string } = {}
		for index, one in buttons do
			for other = index + 1, #buttons do
				local gap = between(one.rect, buttons[other].rect)
				if gap < MIN_GAP then
					table.insert(close, `{one.name} and {buttons[other].name}: {gap} px`)
				end
			end
		end
		expect(table.concat(close, " | ")).toBe("")
	end)
end)
