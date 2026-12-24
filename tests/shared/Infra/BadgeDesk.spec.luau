--!strict
-- Tests for BadgeDesk: names on one side, the ids and the service of Roblox on the other (I1-T1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BadgeDesk = require(ReplicatedStorage.Shared.Infra.BadgeDesk)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local USER_ID = 8000000001
local IDS = { FirstBeast = 11, FullPen = 22, FirstRebirth = 0 }

describe("BadgeDesk", function()
	it("knows which badges were made", function()
		local desk = BadgeDesk.through(IDS, {
			owned = function()
				return {}
			end,
			award = function()
				return true
			end,
		})
		expect(desk.exists("FirstBeast")).toBe(true)
		expect(desk.exists("FirstRebirth")).toBe(false)
		expect(desk.exists("AllBeasts")).toBe(false)
	end)

	it("asks only for the badges that were made, and answers with their names", function()
		local asked: { { number } } = {}
		local desk = BadgeDesk.through(IDS, {
			owned = function(_: number, ids: { number })
				table.sort(ids)
				table.insert(asked, ids)
				return { 22 }
			end,
			award = function()
				return true
			end,
		})
		expect(desk.ownedOf(USER_ID)).toEqual({ "FullPen" })
		expect(asked).toEqual({ { 11, 22 } })
	end)

	it("gives a badge by its id, and never one that was not made", function()
		local given: { { number } } = {}
		local desk = BadgeDesk.through(IDS, {
			owned = function()
				return {}
			end,
			award = function(userId: number, id: number)
				table.insert(given, { userId, id })
				return true
			end,
		})
		expect(desk.award(USER_ID, "FirstBeast")).toBe(true)
		expect(desk.award(USER_ID, "FirstRebirth")).toBe(false)
		expect(given).toEqual({ { USER_ID, 11 } })
	end)
end)
