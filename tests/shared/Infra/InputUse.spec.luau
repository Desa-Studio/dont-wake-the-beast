--!strict
-- Tests for InputUse: which inputs are of a pointer and which of a gamepad. The mouse at rest and a stick that
-- barely moves are neither.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local InputUse = require(ReplicatedStorage.Shared.Infra.InputUse)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local Type, Key = Enum.UserInputType, Enum.KeyCode
local STILL = Vector3.zero
-- What stands for no key: any that is not a stick.
local NO_KEY = Key.World0

describe("InputUse.kindOf", function()
	it("takes a finger, a click and a mouse that moves for a pointer", function()
		expect(InputUse.kindOf(Type.Touch, NO_KEY, STILL, STILL)).toBe("Pointer")
		expect(InputUse.kindOf(Type.MouseButton1, NO_KEY, STILL, STILL)).toBe("Pointer")
		expect(InputUse.kindOf(Type.MouseMovement, NO_KEY, Vector3.xAxis, STILL)).toBe("Pointer")
	end)

	it("says nothing of a mouse that stays where it is, nor of the keyboard", function()
		local somewhere = Vector3.new(300, 200, 0)

		expect(InputUse.kindOf(Type.MouseMovement, NO_KEY, STILL, somewhere)).toBeNil()
		expect(InputUse.kindOf(Type.Keyboard, Key.E, STILL, STILL)).toBeNil()
		expect(InputUse.kindOf(Type.MouseWheel, NO_KEY, STILL, STILL)).toBeNil()
	end)

	it("takes the buttons of any gamepad for a gamepad", function()
		expect(InputUse.kindOf(Type.Gamepad1, Key.ButtonA, STILL, STILL)).toBe("Gamepad")
		expect(InputUse.kindOf(Type.Gamepad8, Key.DPadUp, STILL, STILL)).toBe("Gamepad")
	end)

	it("counts a stick from 0.3 on: at rest it is never quite still", function()
		for _, stick in { Key.Thumbstick1, Key.Thumbstick2 } do
			local function pushed(x: number, y: number): string?
				return InputUse.kindOf(Type.Gamepad1, stick, STILL, Vector3.new(x, y, 0))
			end

			expect(pushed(0.05, -0.04)).toBeNil()
			expect(pushed(-0.29, 0)).toBeNil()
			expect(pushed(-0.31, 0)).toBe("Gamepad")
			-- What counts is how far it goes, not how far on each side.
			expect(pushed(0.25, 0.25)).toBe("Gamepad")
		end
	end)
end)
