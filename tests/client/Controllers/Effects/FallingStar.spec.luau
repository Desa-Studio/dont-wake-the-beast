--!strict
-- Tests for FallingStar: the star crosses the sky and gets to its beast when the server says, also when it
-- turns to another one on its way (spec 007, J4).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Wonders = require(ReplicatedStorage.Shared.Config.Wonders)
local WonderLooks = require(ReplicatedStorage.Shared.Config.WonderLooks)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.Controllers.Effects.WonderSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local STAR = Wonders.Star
local HEAD, PILLAR = "FallingStar", "Pillar"

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local place: Vector3
local at: number

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	-- On the plaza: the star comes from behind the plots.
	harness.here = Vector3.new(0, 3, -30)
	harness.ownPosition = harness.here
	ctx = ClientHarness.boot(harness)
	place = harness.here + Vector3.new(60, 0, -120)
	at = harness.clock:now() + STAR.WarnSeconds
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function call(where: Vector3, kind: string?)
	Steps.send(harness, {
		star = {
			id = "beast-1",
			species = "swamp_common",
			biome = "Swamp",
			x = where.X,
			z = where.Z,
			at = at,
			kind = kind,
		},
	})
end

local function head(): BasePart
	return assert(Steps.lit(harness, HEAD)[1], "expected the star in the sky")
end

describe("FallingStar", function()
	it("marks where it will fall from the call, and crosses the sky at the end", function()
		call(place)
		Steps.wait(harness, 0.6)
		local mark = Steps.lit(harness, PILLAR)
		expect(#mark).toBe(1)
		expect(Steps.apart(mark[1].Position, place) < 0.1).toBe(true)
		expect(Steps.lit(harness, HEAD)).toEqual({})

		Steps.wait(harness, STAR.WarnSeconds - STAR.FlightSeconds)
		expect(#Steps.lit(harness, HEAD)).toBe(1)
	end)

	it("gets to its beast when the server says", function()
		call(place)
		Steps.wait(harness, STAR.WarnSeconds - 0.05)
		expect((head().Position - Vector3.new(place.X, 0, place.Z)).Magnitude < 40).toBe(true)

		Steps.wait(harness, 0.2)
		expect(Steps.lit(harness, HEAD)).toEqual({})
	end)

	it("turns to another beast without a jump", function()
		call(place)
		Steps.wait(harness, STAR.WarnSeconds - 2)
		local before = head().Position
		local other = place + Vector3.new(-90, 0, 40)
		call(other)
		Steps.wait(harness, 1 / 60)
		expect((head().Position - before).Magnitude < 15).toBe(true)

		Steps.wait(harness, 1.9)
		expect(Steps.apart(head().Position, other) < 45).toBe(true)
	end)
end)

describe("FallingStar from the plaza", function()
	it("is in front of who looks at the biomes for its whole way", function()
		for _, z in { -200, -900 } do
			at = harness.clock:now() + STAR.WarnSeconds
			call(Vector3.new(20, 0, z))
			Steps.wait(harness, STAR.WarnSeconds - STAR.FlightSeconds + 0.1)
			for _ = 1, 5 do
				local off = (head().Position - harness.here).Unit
				expect(off:Dot(-Vector3.zAxis) > math.cos(math.rad(60))).toBe(true)
				Steps.wait(harness, 1)
			end
			Steps.wait(harness, 3)
		end
	end)
end)

describe("FallingStar when it falls", function()
	it("bursts where it fell, once", function()
		call(place)
		Steps.wait(harness, STAR.WarnSeconds)
		call(place, "Golden")
		Steps.wait(harness, 1 / 60)
		expect(#Steps.lit(harness, "StarFall")).toBe(1)

		Steps.wait(harness, 3)
		expect(Steps.lit(harness, PILLAR)).toEqual({})
		call(place, "Golden")
		Steps.wait(harness, 1 / 60)
		expect(Steps.lit(harness, "StarFall")).toEqual({})
	end)

	it("ends over the beast that changed, also when it was another one until the end", function()
		local other = place + Vector3.new(-90, 0, 40)
		call(place)
		Steps.wait(harness, STAR.WarnSeconds - 0.05)
		call(other)
		Steps.wait(harness, 0.15)

		local effects = assert(harness.viewRoot:FindFirstChild("Effects"), "expected the effects")
		local ball = effects:FindFirstChild("StarBall", true) :: BasePart
		expect(ball.Transparency < 1).toBe(true)
		expect(Steps.apart(ball.Position, other) < 0.1).toBe(true)
	end)

	it("keeps its light in Low, without specks", function()
		ctx.Effects.setDetail("Low")
		call(place)
		Steps.wait(harness, STAR.WarnSeconds - 1)

		for _, item in head():GetDescendants() do
			if item:IsA("ParticleEmitter") then
				expect(item.Enabled).toBe(false)
			end
		end
		expect(WonderLooks.Star.Head > 0).toBe(true)
	end)
end)
