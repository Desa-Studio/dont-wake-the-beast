--!strict
-- Tests for PajamasRules: what size the cap and the slippers are on each body, when they do not go at all, and how
-- the tail of the cap swings (spec 012, AL).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local PajamasRules = require(ReplicatedStorage.Shared.Rules.PajamasRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local HEAD = Vector3.new(1.2, 1.2, 1.2)

local function cap(head: Vector3, hair: PajamasRules.Box?): PajamasRules.Fit
	local fit = PajamasRules.cap(head, if hair then { hair } else {})
	assert(fit, "expected a cap")
	return fit
end

describe("PajamasRules.cap", function()
	it("is as wide as the head, and sits at its top", function()
		local small, large = cap(HEAD), cap(HEAD * 1.4)

		expect(large.scale / small.scale).toBeCloseTo(1.4, 5)
		-- The drawing has the top of the head 0.625 over its middle.
		expect(small.up + 0.625 * small.scale).toBeCloseTo(0.6, 5)
		expect(large.up + 0.625 * large.scale).toBeCloseTo(0.84, 5)
	end)

	it("follows a tall and narrow head", function()
		local fit = cap(Vector3.new(0.8, 1.6, 0.9))

		expect(fit.scale).toBeCloseTo(0.9 / 1.25, 5)
		expect(fit.up + 0.625 * fit.scale).toBeCloseTo(0.8, 5)
	end)

	it("grows over big hair and goes up with it, but only so far", function()
		local bare = cap(HEAD)
		local big =
			cap(HEAD, { middle = Vector3.new(0, 0.3, 0), size = Vector3.new(1.9, 1.6, 1.9) })
		local huge = cap(HEAD, { middle = Vector3.new(0, 1, 0), size = Vector3.new(6, 6, 6) })

		expect(big.scale > bare.scale).toBe(true)
		expect(big.up > bare.up - 0.625 * (big.scale - bare.scale)).toBe(true)
		expect(huge.scale / bare.scale <= 1.35).toBe(true)
		expect(huge.up <= 0.6).toBe(true)
	end)

	it("does not change for hair that fits under it, or that only falls behind", function()
		local bare = cap(HEAD)

		expect(cap(HEAD, { middle = Vector3.zero, size = HEAD })).toEqual(bare)
		expect(cap(HEAD, { middle = Vector3.new(0, -1, 0.5), size = Vector3.new(1.3, 2.4, 0.6) })).toEqual(
			bare
		)
	end)

	it("does not go on a head that is no head", function()
		for _, head in
			{ Vector3.new(0.3, 0.3, 0.3), Vector3.new(4, 1.2, 1.2), Vector3.new(1.2, 5, 1.2) }
		do
			expect(PajamasRules.cap(head, {})).toBeNil()
		end
	end)
end)

describe("PajamasRules.slipper", function()
	it("covers the foot of the classic body as it was drawn", function()
		expect(PajamasRules.slipper(Vector3.new(1, 0.3, 1))).toEqual(Vector3.one)
	end)

	it("covers a small foot and a long one without getting thin", function()
		for _, foot in
			{ Vector3.new(0.6, 0.55, 0.86), Vector3.new(0.5, 0.3, 1.4), Vector3.new(1.3, 0.8, 0.9) }
		do
			local scale = assert(PajamasRules.slipper(foot), "expected a slipper")

			expect(scale.X >= foot.X and scale.Z >= foot.Z).toBe(true)
			expect(scale.X >= 0.7 * scale.Z - 1e-6 and scale.Z >= 0.8 * scale.X - 1e-6).toBe(true)
		end
	end)

	it("does not go on a foot that is no foot", function()
		for _, foot in
			{ Vector3.new(0.05, 0.05, 0.05), Vector3.new(3, 0.3, 1), Vector3.new(0.4, 0.3, 2.6) }
		do
			expect(PajamasRules.slipper(foot)).toBeNil()
		end
	end)
end)

describe("PajamasRules.swing", function()
	-- Where the tail is after `seconds` at `velocity`, along the axes of the head.
	local function after(
		velocity: Vector3,
		seconds: number,
		from: PajamasRules.Swing?
	): PajamasRules.Swing
		local swing = from or PajamasRules.STILL
		for _ = 1, math.round(seconds * 60) do
			swing = PajamasRules.swing(swing, velocity, 1 / 60)
		end
		return swing
	end

	it("hangs still from who stands", function()
		expect(after(Vector3.zero, 1)).toEqual(PajamasRules.STILL)
	end)

	it("trails behind who walks, and comes back when they stop", function()
		-- The front is at -z.
		local walking = after(Vector3.new(0, 0, -16), 1)
		expect(walking.pitch).toBeLessThan(-0.1)
		expect(math.abs(walking.roll)).toBeLessThan(1e-6)

		local stopped = after(Vector3.zero, 3, walking)
		expect(math.abs(stopped.pitch)).toBeLessThan(0.01)
	end)

	it("never goes farther than its tail reaches, however fast or slow the frames are", function()
		for _, seconds in { 1 / 240, 1 / 15, 0.5, 4 } do
			local swing = PajamasRules.STILL
			for turn = 1, 40 do
				local velocity = Vector3.new(if turn % 2 == 0 then 900 else -900, 400, -900)
				swing = PajamasRules.swing(swing, velocity, seconds)
				expect(math.abs(swing.pitch) <= 0.6 and math.abs(swing.roll) <= 0.6).toBe(true)
			end
		end
	end)
end)
