--!strict
-- Tests for GiantEyeRules: an eye of a giant opens out of its head, cube by cube (spec 007, G1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local GiantEyes = require(ReplicatedStorage.Shared.Config.GiantEyes)
local GiantEyeRules = require(ReplicatedStorage.Shared.Rules.GiantEyeRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- How many cubes of `eye` show each thing.
local function count(eye: GiantEyes.Eye, open: number, glance: number?): { [string]: number }
	local found: { [string]: number } = {}
	for _, cell in GiantEyeRules.cells(eye) do
		local role = GiantEyeRules.roleOf(cell, eye.Half, open, glance or 0)
		if role then
			found[role] = (found[role] or 0) + 1
		end
	end
	return found
end

describe("GiantEyeRules", function()
	it("shows nothing of a shut eye: the mesh has it painted", function()
		for _, eyes in GiantEyes do
			for _, eye in eyes do
				expect(count(eye, 0)).toEqual({})
			end
		end
	end)

	it("opens every eye of every giant wider each time, with its iris and its slit", function()
		for name, eyes in GiantEyes do
			for index, eye in eyes do
				local before = 0
				for _, open in { 0.2, 0.5, 1 } do
					local now = count(eye, open)
					local seen = (now.White or 0) + (now.Iris or 0) + (now.Slit or 0)
					expect({ name, index, seen > before }).toEqual({ name, index, true })
					before = seen
				end
				expect((count(eye, 1).Iris or 0) > 10).toBe(true)
				expect((count(eye, 1).Slit or 0) > 0).toBe(true)
			end
		end
	end)
end)

describe("GiantEyeRules.roleOf", function()
	it("covers with skin what is left in sight of the shut eye", function()
		local eye = GiantEyes.Bull[1]
		local marked, bare = 0, 0
		for _, cell in GiantEyeRules.cells(eye) do
			if cell.isMarked then
				marked += 1
				bare += if GiantEyeRules.roleOf(cell, eye.Half, 0.3, 0) == nil then 1 else 0
			end
		end
		expect(marked > 0).toBe(true)
		expect(bare).toBe(0)
	end)

	it("moves the iris to the side it looks to", function()
		local eye = GiantEyes.Crocodile[1]
		local function middle(glance: number): number
			local sum, found = 0, 0
			for _, cell in GiantEyeRules.cells(eye) do
				if GiantEyeRules.roleOf(cell, eye.Half, 1, glance) == "Slit" then
					sum, found = sum + cell.across, found + 1
				end
			end
			return sum / found
		end
		expect(middle(1)).toBeCloseTo(middle(0) + 1)
	end)
end)
