--!strict
-- Tests for CartRoom: on which side of its owner a cart appears, clear of what stands there.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CartRoom = require(ReplicatedStorage.Shared.Rules.CartRoom)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local HITCH: WorldLayout.Point = { x = 0, z = 0 }
local BEHIND: WorldLayout.Point = { x = 0, z = 1 }
-- The first cart: 5 studs wide and 7 long, its front 4 studs from the hitch.
local CART: WorldLayout.Point = { x = 5, z = 7 }

local function box(x: number, z: number, width: number, depth: number): WorldLayout.Zone
	return { center = { x = x, z = z }, size = { x = width, z = depth } }
end

-- The side the cart takes among `solids`, in whole degrees from behind: positive to the right.
local function sideOf(solids: { WorldLayout.Zone }): number
	local side = CartRoom.side(HITCH, BEHIND, CART, solids)
	return math.round(math.deg(math.atan2(side.x, side.z)))
end

describe("CartRoom.side", function()
	it("is behind the owner where nothing stands", function()
		expect(sideOf({})).toBe(0)
		expect(sideOf({ box(0, 20, 6, 6), box(8, 7, 6, 6) })).toBe(0)
	end)

	it("is the nearest clear side to behind, first to the right", function()
		expect(sideOf({ box(0, 14, 2, 8) })).toBe(30)
		expect(sideOf({ box(0, 14, 2, 8), box(12, 6, 10, 14) })).toBe(-30)
	end)

	it("leaves nothing standing between the owner and the cart", function()
		-- A thin wall the cart itself would stand clear of.
		expect(sideOf({ box(0, 3.2, 40, 0.5) })).toBe(90)
	end)

	it("does not count what the owner stands on as standing in between", function()
		expect(sideOf({ box(0, 0, 6, 6) })).toBe(0)
	end)

	it("is behind the owner when every side is as bad", function()
		expect(sideOf({ box(0, 0, 100, 100) })).toBe(0)
	end)

	it("is the side the cart is least inside something when no side is clear", function()
		-- Walls behind, ahead and at the right, 3 studs away; at the left, 10: the cart needs 11.
		local pocket =
			{ box(0, 9, 60, 12), box(0, -9, 60, 12), box(9, 0, 12, 60), box(-16, 0, 12, 60) }

		expect(sideOf(pocket)).toBe(-90)
	end)
end)
