--!strict
-- Tests for how many hazards a straight walk home meets: about as many in the stages of 200 studs as
-- in the strips of 368 they replaced (decision D10 of spec 003).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- How far a hazard reaches to each side of its middle: from `left` to `right` across the stage.
type Span = { left: number, right: number }

local SEEDS = 400
-- Where the walks go, across the stage: the ground around its way.
local WALKS = { -60, -40, -20, 0, 20, 40, 60 }
-- What those walks met, on average, in the strips of 368 studs.
local BEFORE = { swampMud = 1.37, canyonMud = 0.68, canyonRocks = 0.61, canyonWild = 1.18 }
-- How far from it the stages may be, as a share.
local MARGIN = 0.2

local function spansOf(zones: { WorldLayout.Zone }): { Span }
	local spans: { Span } = {}
	for _, zone in zones do
		local half = zone.size.x / 2
		table.insert(spans, { left = zone.center.x - half, right = zone.center.x + half })
	end
	return spans
end

-- The runs of the wild beasts of Canyon, without the room their ground leaves round them.
local function wildSpans(seed: number): { Span }
	local wild = assert(Biomes.Canyon.Wild, "Canyon has wild beasts")
	local spans: { Span } = {}
	for _, center in SpawnRules.patrols(seed, "Canyon") do
		local half = wild.Length / 2
		table.insert(spans, { left = center.x - half, right = center.x + half })
	end
	return spans
end

-- How many of the spans of `draw` a walk meets, on average over SEEDS seeds and every walk.
local function meets(draw: (seed: number) -> { Span }): number
	local met = 0
	for seed = 1, SEEDS do
		for _, span in draw(seed) do
			for _, x in WALKS do
				if x >= span.left and x <= span.right then
					met += 1
				end
			end
		end
	end
	return met / (SEEDS * #WALKS)
end

-- `now` as a share of `before`, less 1.
local function change(now: number, before: number): number
	return math.abs(now / before - 1)
end

describe("Hazards on the way home", function()
	it("puts as much mud in the way in Swamp as before", function()
		local now = meets(function(seed)
			return spansOf(SpawnRules.mud(seed, "Swamp"))
		end)
		expect(change(now, BEFORE.swampMud)).toBeLessThan(MARGIN)
	end)

	it("puts as much mud in the way in Canyon as before", function()
		local now = meets(function(seed)
			return spansOf(SpawnRules.mud(seed, "Canyon"))
		end)
		expect(change(now, BEFORE.canyonMud)).toBeLessThan(MARGIN)
	end)

	it("puts as many rocks in the way in Canyon as before", function()
		local now = meets(function(seed)
			return spansOf(SpawnRules.rocks(seed, "Canyon"))
		end)
		expect(change(now, BEFORE.canyonRocks)).toBeLessThan(MARGIN)
	end)

	it("runs as many wild beasts across the way in Canyon as before, at the same pace", function()
		local wild = assert(Biomes.Canyon.Wild, "Canyon has wild beasts")
		expect(change(meets(wildSpans), BEFORE.canyonWild)).toBeLessThan(MARGIN)
		expect(2 * wild.Length / wild.Seconds).toBe(16)
	end)
end)

describe("Hazards in the stages", function()
	it("keeps every hazard inside the walls", function()
		for _, name in WorldLayout.biomes() do
			local edge = WorldLayout.biome(name).width / 2 + 1e-6
			for seed = 1, 20 do
				local spans: { Span } = {}
				for _, zones in
					{
						SpawnRules.rocks(seed, name),
						SpawnRules.mud(seed, name),
						SpawnRules.lanes(seed, name),
						SpawnRules.potholes(seed, name),
					}
				do
					for _, span in spansOf(zones) do
						table.insert(spans, span)
					end
				end
				for _, span in spans do
					expect({ name, span.left >= -edge, span.right <= edge }).toEqual({
						name,
						true,
						true,
					})
				end
			end
		end
	end)

	it("lets no beast sleep in the 24 studs next to a wall, where the big pieces go", function()
		for _, name in WorldLayout.biomes() do
			for seed = 1, 20 do
				for _, spawn in SpawnRules.points(seed, name) do
					expect(math.abs(spawn.point.x)).toBeLessThanOrEqual(76)
				end
			end
		end
	end)
end)
