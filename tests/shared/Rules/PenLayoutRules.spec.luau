--!strict
-- Tests for PenLayoutRules: every beast of a pen has a place of its own, however full it is (spec 005,
-- C08).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local PenWalk = require(ReplicatedStorage.Shared.Config.PenWalk)
local PenLayoutRules = require(ReplicatedStorage.Shared.Rules.PenLayoutRules)
local PenSteps = require(ReplicatedStorage.Tests.shared.Rules.PenSteps)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

type Body = PenLayoutRules.Body

local function alike(species: string, count: number): { Body }
	local bodies = {}
	for slot = 1, count do
		table.insert(bodies, PenSteps.bodyOf(slot, species, 1))
	end
	return bodies
end

-- How many of `layout` are on the ring.
local function strollers(layout: PenLayoutRules.Layout): number
	local count = 0
	for _, seat in layout.seats do
		count += if seat.studs then 1 else 0
	end
	return count
end

describe("PenLayoutRules.layout", function()
	it("gives each beast a place, and the same whatever their order", function()
		local bodies = PenSteps.herd(Random.new(3), Economy.PenMax)
		local layout = PenLayoutRules.layout(2, bodies)
		for _, body in bodies do
			expect(layout.seats[body.slot]).toBeDefined()
		end
		Random.new(4):Shuffle(bodies)
		expect(PenLayoutRules.layout(2, bodies)).toEqual(layout)
	end)

	it("draws them at their size while they fit, and smaller only as the pen fills", function()
		expect(PenLayoutRules.layout(1, alike("meadow_common", 10)).scale).toBe(1)
		expect(PenLayoutRules.layout(1, alike("meadow_rare", 6)).scale).toBe(1)
		expect(PenLayoutRules.layout(1, alike("meadow_epic", 4)).scale).toBe(1)
		expect(PenLayoutRules.layout(1, alike("meadow_common", 30)).scale).toBeGreaterThan(0.75)
		-- The worst there is: a full pen of the biggest one.
		expect(PenLayoutRules.layout(1, alike("meadow_epic", 30)).scale).toBeGreaterThan(0.4)
	end)

	it("has some on the ring, always, and the biggest in the middle", function()
		for count = 1, Economy.PenMax do
			local bodies = PenSteps.herd(Random.new(count), count)
			local layout = PenLayoutRules.layout(1, bodies)
			expect(strollers(layout)).toBeGreaterThanOrEqual(count * PenWalk.Strollers)
			local ring, rows = 0, math.huge
			for _, body in bodies do
				if layout.seats[body.slot].studs then
					ring = math.max(ring, body.long)
				else
					rows = math.min(rows, body.long)
				end
			end
			expect(ring).toBeLessThanOrEqual(rows)
		end
	end)

	it("lays out an empty pen", function()
		expect(PenLayoutRules.layout(1, {}).seats).toEqual({})
	end)
end)

describe("PenLayoutRules.onRing", function()
	it("goes round without a jump, facing where it goes", function()
		local ring = PenLayoutRules.layout(1, alike("meadow_common", 8)).ring
		local step = 0.05
		local lastX, lastZ = PenLayoutRules.onRing(ring, -step)
		for studs = 0, ring.length, step do
			local x, z, heading = PenLayoutRules.onRing(ring, studs)
			local went = math.sqrt((x - lastX) ^ 2 + (z - lastZ) ^ 2)
			expect(went).toBeGreaterThan(step * 0.9)
			-- The middle of a beast goes by the outside of the corner: farther than its inner side.
			expect(went).toBeLessThan(step * (1 + ring.out / ring.corner) + 0.001)
			local along = (-(x - lastX) * math.sin(heading) - (z - lastZ) * math.cos(heading))
				/ went
			expect(along).toBeGreaterThan(0.99)
			lastX, lastZ = x, z
		end
	end)
end)
