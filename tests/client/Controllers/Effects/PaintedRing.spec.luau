--!strict
-- Tests for PaintedRing: the light ring of the wave of a mutation is a picture of our own, brought before it
-- is needed; without it, and in `Low`, the wave is of plain arcs, as it was (spec 007, V1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local EffectLooks = require(ReplicatedStorage.Shared.Config.EffectLooks)
local ParticleSheets = require(ReplicatedStorage.Shared.Config.ParticleSheets)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.Controllers.Effects.WonderSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local BURST = "GoldenBurst"
local LOOK = EffectLooks.Bursts[BURST]

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
-- The pictures the client asked for before it needed them.
local asked: { [string]: boolean }

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	asked = {}
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- Starts the client, to which its pictures come or not.
local function boot(comes: boolean)
	harness.preload = function(ids: { string }): boolean
		for _, id in ids do
			asked[id] = true
		end
		return comes
	end
	ctx = ClientHarness.boot(harness)
end

-- Bursts a Golden and lets a third of it go by. Returns where it is.
local function burst(): Instance
	ctx.Effects.burst("Golden", CFrame.new(harness.here))
	Steps.wait(harness, LOOK.Seconds * 0.35)
	local spot = harness.viewRoot:FindFirstChild(BURST, true)
	return assert(spot, "expected the burst")
end

local function painted(spot: Instance): ParticleEmitter?
	for _, item in spot:GetDescendants() do
		if item:IsA("ParticleEmitter") and item.Texture == ParticleSheets.Ring.Texture then
			return item
		end
	end
	return nil
end

-- How many arcs are seen of the light ring, in the color of the burst, and of the dark one.
local function arcs(spot: Instance): { light: number, dark: number }
	local light, dark = 0, 0
	for _, one in spot:GetDescendants() do
		if one:IsA("CylinderHandleAdornment") and one.Visible then
			if one.Color3 == LOOK.WaveColor then
				light += 1
			else
				dark += 1
			end
		end
	end
	return { light = light, dark = dark }
end

describe("The painted ring", function()
	it("is brought before it is needed, with the other pictures", function()
		boot(true)
		local wanted: { [string]: boolean } = {}
		for _, sheet in
			{ ParticleSheets.Star, ParticleSheets.Shard, ParticleSheets.Smoke, ParticleSheets.Ring }
		do
			wanted[assert(sheet.Texture, "expected an id")] = true
		end
		expect(asked).toEqual(wanted)
	end)

	it("lies on the ground under a burst, in the place of the light arcs", function()
		boot(true)
		local spot = burst()
		local ring = assert(painted(spot), "expected a painted ring")
		expect(ring.Orientation).toBe(Enum.ParticleOrientation.VelocityPerpendicular)
		expect((ring.Parent :: Attachment).Position.Y < 0).toBe(true)
		expect(arcs(spot)).toEqual({ light = 0, dark = 3 })
	end)

	it("runs as far as the wave has to", function()
		boot(true)
		local ring = assert(painted(burst()), "expected a painted ring")
		local points = ring.Size.Keypoints
		local studs = LOOK.WaveStuds :: number
		local wide = points[#points].Value
		-- The size of a particle that lies flat goes from its middle to its side (seen in Studio).
		expect(wide >= studs and wide <= 1.25 * studs).toBe(true)
	end)

	it("leaves the arcs when its picture does not come", function()
		boot(false)
		local spot = burst()
		expect(painted(spot)).toBeUndefined()
		expect(arcs(spot)).toEqual({ light = 3, dark = 3 })
	end)

	it("gives way to the arcs in Low, halfway too, and comes back after", function()
		boot(true)
		local spot = burst()
		ctx.Effects.setDetail("Low")
		Steps.wait(harness, 0.05)
		expect(arcs(spot).light).toBe(3)

		Steps.wait(harness, LOOK.Seconds)
		ctx.Effects.setDetail("High")
		expect(arcs(burst())).toEqual({ light = 0, dark = 3 })
	end)
end)

describe("The burst of a mutation", function()
	it("throws pictures of its own", function()
		boot(true)
		local found = false
		for _, item in burst():GetDescendants() do
			found = found
				or item:IsA("ParticleEmitter") and item.Texture == ParticleSheets.Star.Texture
		end
		expect(found).toBe(true)
	end)
end)
