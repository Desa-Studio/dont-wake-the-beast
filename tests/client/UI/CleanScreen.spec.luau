--!strict
-- Tests for how loaded the HUD is at each moment of the game (spec 011, AA): the pieces that
-- serve then and no other, on a phone, a tablet and a PC. A failure lists what is there and the share of the screen
-- it takes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Device = require(ReplicatedStorage.Tests.client.Device)
local ScreenCount = require(ReplicatedStorage.Tests.client.ScreenCount)
local Clean = require(ReplicatedStorage.Tests.client.ScreenStates.Clean)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local CLIENT = StarterPlayer.StarterPlayerScripts.Client
local DEVICES = { "Small", "Tablet", "Desktop" }
-- The one whose HUD folds.
local PHONE = "Small"
-- Longer than any piece takes to come in, in the time of the tweens.
local SETTLE_SECONDS = 0.45

-- What `moment` shows other than what serves then, one line per device.
local function wrongOn(moment: Clean.Moment): string
	jest.resetModules()
	jest.mock(CLIENT.UI.Gallery, function()
		return {
			build = function()
				return { instance = Instance.new("Frame"), destroy = function() end }
			end,
		} :: any
	end)
	local device = Device.mount(ClientHarness.new(), Device.Screens[DEVICES[1]])
	moment.seed(device.harness)
	local lines = {}
	for _, name in DEVICES do
		Device.show(device, Device.Screens[name])
		Stage.playOut(SETTLE_SECONDS)
		Stage.still(device.area)
		local count = ScreenCount.of(device)
		local pieces = table.concat(count.pieces, " ")
		if pieces ~= (if name == PHONE then moment.phone else moment.big) then
			local share = string.format("%.1f%%", count.share * 100)
			table.insert(lines, `{name}: {#count.pieces} pieces, {share}: {pieces}`)
		end
	end
	device.destroy()
	return table.concat(lines, " | ")
end

describe("The HUD at each moment", function()
	for _, moment in Clean do
		it(`shows only what serves: {moment.name}`, function()
			expect(wrongOn(moment)).toBe("")
		end, 60000)
	end
end)
