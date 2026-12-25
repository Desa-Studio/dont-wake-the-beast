--!strict
-- Tests for InputUse: which inputs are of a pointer and which of a gamepad. The mouse at rest and a stick that
-- barely moves are neither. And which take the game: not the mouse that only moves.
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
		-- The left one walks, and the right one only looks around.
		local kinds = { [Key.Thumbstick1] = "Stick", [Key.Thumbstick2] = "Gamepad" }
		for stick, kind in kinds do
			local function pushed(x: number, y: number): string?
				return InputUse.kindOf(Type.Gamepad1, stick, STILL, Vector3.new(x, y, 0))
			end

			expect(pushed(0.05, -0.04)).toBeNil()
			expect(pushed(-0.29, 0)).toBeNil()
			expect(pushed(-0.31, 0)).toBe(kind)
			-- What counts is how far it goes, not how far on each side.
			expect(pushed(0.25, 0.25)).toBe(kind)
		end
	end)
end)

describe("InputUse.isTaken", function()
	local far = Vector3.new(0, 0.8, 0)

	it("counts every key, button and finger", function()
		expect(InputUse.isTaken(Type.Keyboard, Key.W, STILL)).toBe(true)
		expect(InputUse.isTaken(Type.MouseButton2, NO_KEY, STILL)).toBe(true)
		expect(InputUse.isTaken(Type.Touch, NO_KEY, STILL)).toBe(true)
		expect(InputUse.isTaken(Type.Gamepad1, Key.ButtonA, STILL)).toBe(true)
		expect(InputUse.isTaken(Type.MouseWheel, NO_KEY, STILL)).toBe(true)
	end)

	it("counts a trigger that is pulled, and not one that drifts", function()
		for _, trigger in { Key.ButtonL2, Key.ButtonR2 } do
			expect(InputUse.isTaken(Type.Gamepad1, trigger, Vector3.zAxis)).toBe(true)
			expect(InputUse.isTaken(Type.Gamepad1, trigger, Vector3.zAxis * 0.05)).toBe(false)
		end
	end)

	it("counts a stick that goes far, and neither one at rest nor the mouse", function()
		expect(InputUse.isTaken(Type.Gamepad1, Key.Thumbstick2, far)).toBe(true)
		expect(InputUse.isTaken(Type.Gamepad1, Key.Thumbstick2, far * 0.1)).toBe(false)
		expect(InputUse.isTaken(Type.MouseMovement, NO_KEY, far)).toBe(false)
		expect(InputUse.isTaken(Type.Focus, NO_KEY, STILL)).toBe(false)
	end)
end)
