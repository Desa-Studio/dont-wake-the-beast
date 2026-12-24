--!strict
-- Tests for NightView: the edge of the dark crosses the map, the fireflies come out and each sleeping beast
-- near the camera glows while it is night, and nothing of it stays after (spec 007, J1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Looks = require(ReplicatedStorage.Shared.Config.NightLooks)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local night: NightRules.Moment

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	night = NightRules.at(harness.clock:now())
end)

afterEach(function()
	jest.restoreAllMocks()
	ClientHarness.destroy(harness)
end)

-- Brings the clock to `at`, with a frame long enough for every look: the one after that in which
-- NightControls sees the time.
local function goTo(at: number)
	ClientHarness.advance(harness, at - harness.clock:now())
	ClientHarness.check(harness)
end

local function views(): Instance
	return assert(harness.viewRoot:FindFirstChild("NightViews"), "expected the views of the night")
end

-- Where the edge is along the way, or nil while it does not show.
local function edgeZ(): number?
	local edge = views():FindFirstChild("Edge")
	return if edge and edge:IsA("BasePart") then edge.Position.Z else nil
end

local function hasFireflies(): boolean
	local emitter = views():FindFirstChild("Fireflies", true) :: ParticleEmitter
	return emitter.Enabled
end

-- The beasts that glow now.
local function glowing(): number
	local count = 0
	for _, item in views():GetDescendants() do
		if item:IsA("ParticleEmitter") and item.Name == "Glow" and item.Enabled then
			count += 1
		end
	end
	return count
end

describe("NightView", function()
	it("takes the edge of the dark and that of the dawn from the plaza to the end", function()
		expect(edgeZ()).toBeNil()
		goTo(night.startsAt + 0.2)
		local first = assert(edgeZ(), "expected an edge")
		goTo(night.startsAt + 1.8)
		local last = assert(edgeZ(), "expected an edge")
		expect(first > last).toBe(true)
		local stages = WorldLayout.stages()
		expect(last >= stages.center.z - stages.size.z / 2).toBe(true)

		goTo(night.startsAt + 10)
		expect(edgeZ()).toBeNil()
		goTo(night.endsAt + 1)
		expect(edgeZ()).never.toBeNil()
		goTo(night.endsAt + 10)
		expect(edgeZ()).toBeNil()
	end)

	it("brings the fireflies out with the warning and takes them away at dawn", function()
		goTo(night.startsAt - 20)
		expect(hasFireflies()).toBe(false)
		goTo(night.startsAt - 10)
		expect(hasFireflies()).toBe(true)
		goTo(night.startsAt + 10)
		expect(hasFireflies()).toBe(true)
		goTo(night.endsAt + 1)
		expect(hasFireflies()).toBe(false)
	end)
end)

describe("NightView and the beasts", function()
	it("makes the sleeping ones near the camera glow at night alone", function()
		ClientHarness.beast(harness, "Sleeping", Vector3.new(5, 0, 0))
		ClientHarness.beast(harness, "Sleeping", Vector3.new(0, 0, 9))
		ClientHarness.beast(harness, "Carried", Vector3.new(0, 0, 4))
		ClientHarness.beast(harness, "Sleeping", Vector3.new(Looks.Glow.Reach + 50, 0, 0))
		ClientHarness.check(harness)
		goTo(night.startsAt - 5)
		expect(glowing()).toBe(0)
		goTo(night.startsAt + 5)
		expect(glowing()).toBe(2)
		goTo(night.endsAt + 1)
		expect(glowing()).toBe(0)
	end)

	it("makes a stray glow by day too", function()
		local stray = ClientHarness.beast(harness, "Sleeping", Vector3.new(5, 0, 0))
		stray:SetAttribute("Stray", "Meadow")
		ClientHarness.beast(harness, "Sleeping", Vector3.new(0, 0, 9))
		ClientHarness.check(harness)
		goTo(night.startsAt - 60)
		expect(glowing()).toBe(1)
	end)

	it("takes the glow from one that somebody captured", function()
		local beast = ClientHarness.beast(harness, "Sleeping", Vector3.new(5, 0, 0))
		ClientHarness.check(harness)
		goTo(night.startsAt + 5)
		expect(glowing()).toBe(1)
		beast:SetAttribute("State", "Carried")
		goTo(night.startsAt + 6)
		expect(glowing()).toBe(0)
	end)

	it("never makes more than its reserve glow", function()
		for index = 1, Looks.Glow.Count + 5 do
			ClientHarness.beast(harness, "Sleeping", Vector3.new(index, 0, 0))
		end
		ClientHarness.check(harness)
		goTo(night.startsAt + 5)
		expect(glowing()).toBe(Looks.Glow.Count)
	end)
end)

describe("NightView with less to see", function()
	it("shows nothing with the effects at their lowest, also from the middle of a night", function()
		ClientHarness.beast(harness, "Sleeping", Vector3.new(5, 0, 0))
		ClientHarness.check(harness)
		goTo(night.startsAt + 1)
		ctx.NightView.setDetail("Low")
		goTo(night.startsAt + 1.1)
		expect({ glowing(), hasFireflies(), edgeZ() == nil }).toEqual({ 0, false, true })
	end)

	it("has no edge nor fireflies for who asked for less motion", function()
		local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
		jest.spyOn(CameraShot, "isStill").mockReturnValue(true)
		goTo(night.startsAt + 1)
		expect({ hasFireflies(), edgeZ() == nil }).toEqual({ false, true })
	end)
end)
