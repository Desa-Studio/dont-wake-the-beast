--!strict
-- Tests for NightView: the edge of the dark crosses the map, the fireflies come out and each sleeping beast
-- near the camera glows while it is night, and nothing of it stays after (spec 007, J1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local EffectLooks = require(ReplicatedStorage.Shared.Config.EffectLooks)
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

-- Whether the stars twinkle.
local function hasStars(): boolean
	local emitter = views():FindFirstChild("Stars", true)
	return emitter ~= nil and emitter:IsA("ParticleEmitter") and emitter.Enabled
end

describe("NightView and its edge", function()
	it("crosses the map from side to side: a strip along the way and a veil that stands", function()
		goTo(night.startsAt + 0.5)
		local edge = assert(views():FindFirstChild("Edge"), "expected an edge") :: BasePart
		-- A beam goes from one attachment to the other and is as wide as it says along their Y.
		local ways: { [string]: Vector3 } = { Strip = Vector3.zAxis, Veil = Vector3.yAxis }
		for name, way in ways do
			local beam = edge:FindFirstChild(name) :: Beam
			local from, to = beam.Attachment0 :: Attachment, beam.Attachment1 :: Attachment
			local length = (to.WorldPosition - from.WorldPosition).Unit
			expect(math.abs(length:Dot(way))).toBeCloseTo(1, 4)
			for _, attachment in { from, to } do
				expect(math.abs(attachment.WorldCFrame.YVector:Dot(Vector3.xAxis))).toBeCloseTo(
					1,
					4
				)
			end
			expect(beam.Width0 >= WorldLayout.stages().size.x).toBe(true)
		end
	end)
end)

describe("NightView and the sky", function()
	it("lights the stars as the dark falls and puts them out at dawn", function()
		goTo(night.startsAt - 5)
		expect(hasStars()).toBe(false)
		goTo(night.startsAt + 1)
		expect(hasStars()).toBe(true)
		goTo(night.endsAt - 1)
		expect(hasStars()).toBe(true)
		goTo(night.endsAt + 1)
		expect(hasStars()).toBe(false)
	end)

	it("has no stars of its own with the effects at their lowest", function()
		ctx.NightView.setDetail("Low")
		goTo(night.startsAt + 5)
		expect(hasStars()).toBe(false)
	end)

	it("never veils the screen more than a flash may, nor shines through it", function()
		for _, edge in { Looks.Dark, Looks.Dawn } do
			expect(1 - edge.Veil <= EffectLooks.Flash.Opacity + 1e-6).toBe(true)
		end
	end)
end)

-- Where the glow of each beast is, by the light that has it.
local function places(): { [Instance]: Vector3 }
	local found = {}
	for _, item in views():GetDescendants() do
		if item:IsA("ParticleEmitter") and item.Name == "Glow" and item.Enabled then
			found[item] = (item.Parent :: Attachment).WorldPosition
		end
	end
	return found
end

-- Where the marks of the strays are.
local function marked(): { Vector3 }
	local found = {}
	for _, item in views():GetDescendants() do
		if item:IsA("ParticleEmitter") and item.Name == "Mist" and item.Enabled then
			table.insert(found, (item.Parent :: BasePart).Position)
		end
	end
	return found
end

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

	it("marks a stray by day and at night, and no other", function()
		local stray = ClientHarness.beast(harness, "Sleeping", Vector3.new(5, 0, 0))
		stray:SetAttribute("Stray", "Meadow")
		ClientHarness.beast(harness, "Sleeping", Vector3.new(0, 0, 9))
		ClientHarness.check(harness)
		goTo(night.startsAt - 60)
		expect(marked()).toEqual({ stray:GetPivot().Position })
		goTo(night.startsAt + 5)
		expect(marked()).toEqual({ stray:GetPivot().Position })
		stray:SetAttribute("State", "Carried")
		goTo(night.startsAt + 6)
		expect(marked()).toEqual({})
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
end)

describe("NightView and its reserve of lights", function()
	it("leaves each light on its beast as others come nearer", function()
		for index = 1, Looks.Glow.Count do
			ClientHarness.beast(harness, "Sleeping", Vector3.new(20 + index, 0, 0))
		end
		ClientHarness.check(harness)
		goTo(night.startsAt + 5)
		local before = places()
		ClientHarness.beast(harness, "Sleeping", Vector3.new(3, 0, 0))
		ClientHarness.check(harness)
		goTo(night.startsAt + 6)
		local moved = 0
		for light, at in places() do
			moved += if (before[light] - at).Magnitude > 0.01 then 1 else 0
		end
		expect(moved).toBe(1)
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

describe("NightView and how much it draws", function()
	-- The goal of docs/research/05-rendimiento.md for all that shows at once.
	local MOST = 150

	it("keeps the fullest night under the particles a phone can take", function()
		for index = 1, Looks.Glow.Count + Looks.Stray.Count do
			local beast = ClientHarness.beast(harness, "Sleeping", Vector3.new(index, 0, 0))
			beast:SetAttribute("Stray", if index <= Looks.Stray.Count then "Meadow" else nil)
		end
		ClientHarness.check(harness)
		goTo(night.startsAt + 5)
		local alive = 0
		local names: { [string]: number } = {}
		for _, item in views():GetDescendants() do
			if item:IsA("ParticleEmitter") and item.Enabled then
				names[item.Name] = (names[item.Name] or 0) + 1
				local life = item.Lifetime
				local steady = item.Rate * (life.Min + life.Max) / 2
				-- Those of the fall are all there until the first of them go.
				local burst = if item.Name == "Stars" then Looks.Stars.First else 0
				alive += math.max(steady, burst + item.Rate * life.Min)
			end
		end
		expect(names).toEqual({
			Stars = 1,
			Fireflies = 1,
			Glow = Looks.Glow.Count,
			Sparks = Looks.Stray.Count,
			Mist = Looks.Stray.Count,
		})
		expect(alive).toBeLessThan(MOST)
	end)
end)

-- The step of the story of a Legendary in which it gets to the pen of `plot`.
local function getHome(plot: number)
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	local story =
		{ number = 1, stage = "home", species = "meadow_legendary", who = "Kid1", plot = plot }
	listener({ values = { legendaryStory = story }, cleared = {} })
end

-- Whether the gold rains, and over which spot.
local function shower(): (boolean, Vector3)
	local part = assert(views():FindFirstChild("Shower"), "expected the shower") :: BasePart
	local isOn = (part:FindFirstChild("Ray") :: Beam).Enabled
	for _, item in part:GetChildren() do
		if item:IsA("ParticleEmitter") then
			-- The gold and the light go together.
			expect(item.Enabled).toBe(isOn)
		end
	end
	return isOn, part.Position
end

describe("NightView and a Legendary that got home", function()
	it("rains gold over the pen of who got it there, for a while", function()
		expect((shower())).toBe(false)
		getHome(6)
		local isOn, at = shower()
		local pen = WorldLayout.plot(6).pen
		expect(isOn).toBe(true)
		expect({ at.X, at.Z }).toEqual({ pen.x, pen.z })
		harness.frame:Fire(Looks.Shower.Seconds + 0.1)
		expect((shower())).toBe(false)
	end)

	it("rains nothing with the effects at their lowest, nor over a plot there is not", function()
		getHome(99)
		expect((shower())).toBe(false)
		ctx.NightView.setDetail("Low")
		getHome(6)
		expect((shower())).toBe(false)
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
