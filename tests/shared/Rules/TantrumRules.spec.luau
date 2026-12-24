--!strict
-- Tests for TantrumRules: every species has its own tantrum, each one starts and ends where the beast
-- stands, never goes into the ground, and gives the drawing back to its body in time.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Beasts = require(ReplicatedStorage.Shared.Config.Beasts)
local Legendary = require(ReplicatedStorage.Shared.Config.Legendary)
local Tantrums = require(ReplicatedStorage.Shared.Config.Tantrums)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local TantrumRules = require(ReplicatedStorage.Shared.Rules.TantrumRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local HALF = Vector3.new(1.2, 1, 2.1)
-- Longer ahead than behind, as most of them are.
local BOX: TantrumRules.Box = { low = Vector3.new(-1.2, -1, -3), high = Vector3.new(1.2, 1.5, 2) }
local KINDS: { Tantrums.Kind } = {
	"Stomp",
	"Ram",
	"Flop",
	"Swipe",
	"Pound",
	"Flap",
	"Spin",
	"Roar",
}

local function speciesIds(): { string }
	local ids = {}
	for _, species in Beasts do
		table.insert(ids, species.id)
	end
	for _, species in Legendary.Species do
		table.insert(ids, species.id)
	end
	return ids
end

-- A tantrum of `kind` as strong as `power`.
local function planOf(kind: Tantrums.Kind, power: number?): TantrumRules.Plan
	return { kind = kind, seconds = Tantrums.Kinds[kind].Seconds, power = power or 1 }
end

-- How high over the ground the lowest of the four feet is, below 0 through it.
local function heightOf(at: CFrame): number
	local least = math.huge
	for _, x in { BOX.low.X, BOX.high.X } do
		for _, z in { BOX.low.Z, BOX.high.Z } do
			least = math.min(least, (at * Vector3.new(x * 0.7, BOX.low.Y, z)).Y)
		end
	end
	return least - BOX.low.Y
end

-- How far the corner of the body that moves most ever is from its place.
local function reachOf(plan: TantrumRules.Plan): number
	local most = 0
	for step = 0, 100 do
		local at = TantrumRules.gesture(plan, plan.seconds * step / 100, BOX)
		for _, corner in { HALF, HALF * Vector3.new(-1, 1, -1), HALF * Vector3.new(1, 1, -1) } do
			most = math.max(most, (at * corner - corner).Magnitude)
		end
	end
	return most
end

describe("TantrumRules.planOf", function()
	it("gives each of the 25 species one of the eight, and uses them all", function()
		local ids, used = speciesIds(), {}
		expect(#ids).toBe(25)
		for _, id in ids do
			expect(Tantrums.Species[id]).never.toBeNil()
			used[TantrumRules.planOf(id, false).kind] = true
		end
		for _, kind in KINDS do
			expect(used[kind]).toBe(true)
		end
	end)

	it("never repeats one inside a biome", function()
		local seen: { [string]: boolean } = {}
		for _, id in speciesIds() do
			local biome = (BeastRegistry.get(id) :: { biome: string }).biome
			local key = `{biome} {TantrumRules.planOf(id, false).kind}`
			expect(seen[key]).toBeNil()
			seen[key] = true
		end
	end)

	it("lasts from 1.2 to 2 seconds, and a Legendary throws the biggest one", function()
		for _, id in speciesIds() do
			local plan = TantrumRules.planOf(id, false)
			expect(plan.seconds).toBeGreaterThanOrEqual(1.2)
			expect(plan.seconds).toBeLessThanOrEqual(2)
		end
		for _, species in Legendary.Species do
			local plan = TantrumRules.planOf(species.id, false)
			expect(plan.seconds).toBe(2)
			expect(plan.power).toBeGreaterThan(1)
		end
	end)

	it("halves it for who asked for less motion, and knows one for a new species", function()
		expect(TantrumRules.planOf("meadow_common", true).power).toBe(0.5)
		expect(TantrumRules.planOf("nobody", false).power).toBe(1)
	end)
end)

describe("TantrumRules.gesture", function()
	for _, kind in KINDS do
		it(`starts and ends {kind} where the beast stands`, function()
			local plan = planOf(kind)
			for _, seconds in { 0, plan.seconds } do
				local at = TantrumRules.gesture(plan, seconds, BOX)
				expect(at:FuzzyEq(CFrame.identity, 1e-2)).toBe(true)
			end
		end)

		it(`shows {kind} from far, over the ground`, function()
			for _, power in { 0.5, 1, Tantrums.LegendaryPower } do
				local plan = planOf(kind, power)
				for step = 0, 60 do
					local at = TantrumRules.gesture(plan, plan.seconds * step / 60, BOX)
					expect(heightOf(at)).toBeGreaterThan(-0.01)
				end
			end
			expect(reachOf(planOf(kind))).toBeGreaterThan(1.2)
			expect(reachOf(planOf(kind, 0.5))).toBeLessThan(reachOf(planOf(kind)) + 1e-3)
		end)

		it(`hits the ground with {kind} before it is over`, function()
			local last = 0
			for _, beat in Tantrums.Kinds[kind].Beats do
				expect(beat.At).toBeGreaterThan(last)
				expect(beat.At).toBeLessThanOrEqual(1)
				last = beat.At
			end
			expect(last).toBeGreaterThan(0)
		end)
	end
end)

describe("TantrumRules.gesture on its feet", function()
	it("never floats while it is up on its hind legs or roars", function()
		for step = 0, 30 do
			local roar = planOf("Roar")
			local at = TantrumRules.gesture(roar, roar.seconds * step / 30, BOX)
			expect(math.abs(heightOf(at))).toBeLessThan(0.01)
		end
	end)
end)

describe("TantrumRules.follow", function()
	local FROM = CFrame.new(10, 2, 0)
	local PLAN: TantrumRules.Plan = { kind = "Stomp", seconds = 1.4, power = 1 }

	it("stays where it woke up while the body has gone only a little", function()
		local at = TantrumRules.follow(PLAN, FROM, FROM * CFrame.new(0, 0, -2), 1.2)
		expect(at:FuzzyEq(FROM, 1e-3)).toBe(true)
	end)

	it("is dragged along so that it is never farther than the leash", function()
		local body = FROM * CFrame.new(0, 0, -9)
		local at = TantrumRules.follow(PLAN, FROM, body, 1.4)
		expect((at.Position - body.Position).Magnitude).toBeLessThanOrEqual(
			Tantrums.LeashStuds + 1e-3
		)
	end)

	it("is on its body within half a second", function()
		local body = FROM * CFrame.new(0, 0, -9) * CFrame.Angles(0, 1, 0)
		local at = TantrumRules.follow(PLAN, FROM, body, PLAN.seconds + 0.5)
		expect(at:FuzzyEq(body, 1e-3)).toBe(true)
	end)
end)

describe("TantrumRules.place", function()
	it("keeps the gesture on the leash too", function()
		local from = CFrame.new(0, 2, 0)
		local body = from * CFrame.new(0, 0, 9)
		local plan = { kind = "Ram" :: Tantrums.Kind, seconds = 1.3, power = 1.3 }
		for step = 0, 40 do
			local at = TantrumRules.place(plan, from, body, plan.seconds * step / 40, BOX)
			local way = at.Position - body.Position
			expect(Vector2.new(way.X, way.Z).Magnitude).toBeLessThanOrEqual(
				Tantrums.LeashStuds + 1e-3
			)
		end
	end)
end)
