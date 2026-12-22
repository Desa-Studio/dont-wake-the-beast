--!strict
-- Tests for ChatWindow: how small Roblox's chat window gets to fit where the HUD leaves room. What it
-- does to the real window is checked in Studio: the tests have none.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ChatWindow = require(ReplicatedStorage.Shared.Infra.ChatWindow)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- The safe area of a phone of 667 x 375 and of a PC of 1920 x 1080.
local PHONE = Vector2.new(666, 316)
local PC = Vector2.new(1919, 1021)

describe("ChatWindow.scalesFor", function()
	it("narrows the window to end where the room does", function()
		local width, height = ChatWindow.scalesFor(PHONE, Vector2.new(212, 316))

		-- Measured in Studio: 8 px off the edge and 266.4 px wide at its natural size.
		expect(8 + width * 266.4).toBeCloseTo(212)
		expect(height).toBe(1)
	end)

	it("never makes it larger than Roblox does nor smaller than Roblox allows", function()
		expect({ ChatWindow.scalesFor(PC, PC) }).toEqual({ 1, 1 })
		expect({ ChatWindow.scalesFor(PHONE, Vector2.zero) }).toEqual({ 0.5, 0.5 })
	end)

	it("leaves it as it is on a screen without a size yet", function()
		expect({ ChatWindow.scalesFor(Vector2.zero, Vector2.zero) }).toEqual({ 1, 1 })
	end)
end)
