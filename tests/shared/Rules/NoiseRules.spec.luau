--!strict
-- Tests for NoiseRules: who hears a player who runs, as Services/Beasts/Loose works it out, and how far along its
-- way the wave that shows it is.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Noise = require(ReplicatedStorage.Shared.Config.Noise)
local Trip = require(ReplicatedStorage.Shared.Config.Trip)
local NoiseRules = require(ReplicatedStorage.Shared.Rules.NoiseRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local HERE = Vector3.new(10, 3, -100)

-- Beasts that sleep so many studs from HERE, on the ground.
local function asleep(studs: { number }): { { position: Vector3 } }
	local beasts = {}
	for _, away in studs do
		table.insert(beasts, { position = HERE + Vector3.new(0, -2, -away) })
	end
	return beasts
end

describe("NoiseRules.levelOf", function()
	it("is heard as far as the rule says, on the ground, and no farther", function()
		expect(NoiseRules.levelOf(HERE, asleep({ Trip.NoticeDistance }))).toBe("Heard")
		expect(NoiseRules.levelOf(HERE, asleep({ Trip.NoticeDistance + 0.1 }))).toBe("Quiet")
	end)

	it("is of the one that hears, however many do not", function()
		expect(NoiseRules.levelOf(HERE, asleep({ 20, 5, 23 }))).toBe("Heard")
	end)

	it("is nothing worth showing with no beast around", function()
		expect(NoiseRules.levelOf(HERE, {})).toBeNil()
		local far = Trip.NoticeDistance * Noise.NearFactor + 0.1
		expect(NoiseRules.levelOf(HERE, asleep({ far }))).toBeNil()
	end)
end)

describe("NoiseRules.wave", function()
	it("grows from the feet to its size, stays there and fades", function()
		local from = NoiseRules.wave(0)
		expect(from).toBeCloseTo(Noise.From, 5)
		local whole, none = NoiseRules.wave(Noise.GrowSeconds)
		expect({ whole, none }).toEqual({ 1, 0 })
		local stays, fading = NoiseRules.wave((Noise.FadeAt + Noise.Seconds) / 2)
		expect(stays).toBe(1)
		expect(fading > 0 and fading < 1).toBe(true)
		local _, gone = NoiseRules.wave(Noise.Seconds)
		expect(gone).toBe(1)
	end)

	it("never goes past where it is heard", function()
		local last = 0
		for step = 0, 40 do
			local share = NoiseRules.wave(step / 40 * Noise.Seconds)
			expect(share >= last and share <= 1).toBe(true)
			last = share
		end
	end)
end)

describe("NoiseRules.edgeOn", function()
	it("is thinner on the screen of a computer, where the whole one looks like a rail", function()
		expect(NoiseRules.edgeOn(1080)).toBe(Noise.FineEdge)
		expect(NoiseRules.edgeOn(Noise.FineFrom)).toBe(Noise.FineEdge)
		expect(Noise.FineEdge < Noise.Edge).toBe(true)
	end)

	it("is whole on that of a phone, which breaks a thinner one into dots", function()
		-- The tallest phone and the lowest one there are in Studio, on their side.
		for _, height in { 440, 360 } do
			expect(NoiseRules.edgeOn(height)).toBe(Noise.Edge)
		end
	end)
end)
