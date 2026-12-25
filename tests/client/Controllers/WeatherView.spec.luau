--!strict
-- Tests for WeatherView: the weather of a stage falls round the player in its turn, comes in and goes out
-- little by little, halves with a beast on top and is only light and a few drops in Low (spec 007, W1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Weather = require(ReplicatedStorage.Shared.Config.Weather)
local WeatherLooks = require(ReplicatedStorage.Shared.Config.WeatherLooks)
local WeatherRules = require(ReplicatedStorage.Shared.Rules.WeatherRules)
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
-- The light laid last: how much of which.
local light: { look: unknown, share: number }
local isAirHushed: boolean

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	light, isAirHushed = { look = nil, share = 0 }, false
	-- The frames of a test are as long as those of a slow phone, and Auto would go down to Low.
	ctx.SettingsControls.setEffects("High")
	jest.spyOn(ctx.AmbienceView, "setLayer")
		.mockImplementation(function(name: string, look: unknown, share: number)
			if name == "weather" then
				light = { look = look, share = share }
			end
		end)
	jest.spyOn(ctx.SceneryView, "hushAir").mockImplementation(function(isHushed: boolean)
		isAirHushed = isHushed
	end)
end)

afterEach(function()
	jest.restoreAllMocks()
	ClientHarness.destroy(harness)
end)

-- When the next turn of `stage` starts.
local function turnOf(stage: string): number
	local now = math.ceil(harness.clock:now())
	while true do
		local weather = WeatherRules.at(now, stage)
		if weather and weather.startsAt >= harness.clock:now() then
			return weather.startsAt
		end
		now += 1
	end
end

local function stand(stage: string)
	local strip = WorldLayout.biome(stage)
	harness.ownPosition = Vector3.new(0, 3, -(strip.start + strip.length / 2))
	harness.here = (harness.ownPosition :: Vector3) + Vector3.new(0, 8, 14)
end

-- Lets `seconds` go by, frame by frame.
local function pass(seconds: number)
	for _ = 1, math.round(seconds * 20) do
		harness.clock:advance(0.05)
		harness.frame:Fire(0.05)
	end
end

-- Stands in `stage` with its weather `second` seconds old.
local function goTo(stage: string, second: number)
	stand(stage)
	-- Long enough for the last weather to go and this one to come.
	local lead = 2 * WeatherLooks.CrossSeconds + 1
	harness.clock:advance(turnOf(stage) + second - lead - harness.clock:now())
	pass(lead)
end

local function views(): Instance
	return assert(harness.viewRoot:FindFirstChild("WeatherViews"), "expected the weather")
end

-- What each emitter that is on makes per second, by `<weather>/<layer>`.
local function falling(): { [string]: number }
	local rates: { [string]: number } = {}
	for _, one in views():GetDescendants() do
		if one:IsA("ParticleEmitter") and one.Enabled then
			local part = one.Parent :: BasePart
			local name = `{part.Name}/{one.Name}`
			rates[name] = (rates[name] or 0) + one.Rate
		end
	end
	return rates
end

local function countOf(rates: { [string]: number }): number
	local count = 0
	for _ in rates do
		count += 1
	end
	return count
end

local function carry()
	local listener = assert(harness.stateListener, "expected the client to listen")
	listener({
		values = {
			trip = {
				{ id = "a", species = "meadow_common", value = 90, at = 0, rate = 1, weight = 1 },
			},
		},
		cleared = {},
	})
end

describe("WeatherView", function()
	it("shows the weather of each stage in its turn, with its light, and hushes the air", function()
		for stage, kind in Weather.Kinds do
			goTo(stage, 20)
			local look = WeatherLooks.Looks[kind]
			local rates = falling()
			expect(countOf(rates)).toBe(#look.Layers)
			for _, layer in look.Layers do
				expect(rates[`{kind}/{layer.Name}`]).toBeCloseTo(layer.Rate * layer.Copies, 3)
			end
			-- Equal, not the same: the client has a copy of its own of each module.
			expect(light.look).toEqual(look.Light)
			expect(light.share).toBe(1)
			expect(isAirHushed).toBe(true)
		end
	end)

	it("comes in and goes out little by little, and leaves nothing", function()
		goTo("Swamp", 2)
		expect(light.share > 0.4 and light.share < 0.6).toBe(true)
		pass(56)
		expect(light.share > 0.4 and light.share < 0.6).toBe(true)
		pass(4)
		expect(falling()).toEqual({})
		expect(light.look).toBeNil()
		expect(isAirHushed).toBe(false)
	end)
end)

describe("WeatherView at a gate and in the wind", function()
	it("tells of the weather that begins and of its end, for the sounds", function()
		local told: { string } = {}
		ctx.Moments.WeatherTurned:Connect(function(kind: string?)
			table.insert(told, kind or "over")
		end)
		goTo("Volcano", 20)
		pass(45)
		task.wait()
		expect(told).toEqual({ "Ashfall", "over" })
	end)

	it("does not jump at a gate between the weather and the sun", function()
		goTo("Frost", 20)
		stand("Volcano")
		local last = light.share
		for _ = 1, 40 do
			pass(0.05)
			expect(last - light.share <= 0.05 / WeatherLooks.CrossSeconds + 1e-6).toBe(true)
			last = light.share
		end
		pass(0.2)
		expect(light.look).toBeNil()
		expect(falling()).toEqual({})
	end)
end)

describe("WeatherView round the player", function()
	it("falls ahead of the camera wherever it looks, and the big dust far from it", function()
		goTo("Canyon", 20)
		local own = harness.ownPosition :: Vector3
		for _, back in { Vector3.zAxis, -Vector3.zAxis, Vector3.xAxis, -Vector3.xAxis } do
			harness.here = own + back * 14 + Vector3.new(0, 8, 0)
			pass(0.1)
			local seen = 0
			for _, part in views():GetDescendants() do
				if part:IsA("BasePart") and part.Name == "Sandstorm" then
					seen += 1
					local emitter = part:FindFirstChildOfClass("ParticleEmitter") :: ParticleEmitter
					local nearest = (harness.here - part.Position):Dot(back) - part.Size.Z / 2
					expect(nearest > 0).toBe(true)
					expect(nearest > 60).toBe(emitter.Name == "Dust")
					expect(math.abs(part.CFrame.LookVector:Dot(back))).toBeCloseTo(1, 3)
				end
			end
			expect(seen).toBe(#WeatherLooks.Looks.Sandstorm.Layers)
		end
	end)

	it("goes on fading for who died in it, and gives the air back", function()
		goTo("Swamp", 20)
		harness.ownPosition = nil
		pass(3)
		expect(falling()).toEqual({})
		expect(light.look).toBeNil()
		expect(isAirHushed).toBe(false)
	end)
end)

describe("WeatherView with less of it", function()
	it("halves with a beast on top, without a jump", function()
		goTo("Frost", 20)
		carry()
		pass(0.1)
		expect(light.share > 0.9).toBe(true)
		pass(3)
		expect(light.share).toBeCloseTo(WeatherLooks.CarryingShare, 3)
		local streaks = WeatherLooks.Looks.Blizzard.Layers[1]
		expect(falling()["Blizzard/Streaks"]).toBeCloseTo(
			streaks.Rate * streaks.Copies * WeatherLooks.CarryingShare,
			3
		)
	end)

	it("leaves the light and a few drops in Low", function()
		goTo("Swamp", 20)
		ctx.WeatherView.setDetail("Low")
		pass(0.1)
		local drops = WeatherLooks.Looks.Rain.Layers[1]
		local left = drops.Rate * drops.Copies * WeatherLooks.LowShare
		expect(falling()).toEqual({ ["Rain/Drops"] = left })
		expect(light.share).toBe(1)
	end)

	it("is only light for who asked for less motion", function()
		local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
		jest.spyOn(CameraShot, "isStill").mockReturnValue(true)
		goTo("Meadow", 25)
		expect(falling()).toEqual({})
		expect(light.share).toBe(1)
		for _, one in views():GetDescendants() do
			expect(one:IsA("Beam") and one.Enabled).toBe(false)
		end
	end)
end)

describe("WeatherView rainbow", function()
	local function bands(): { Beam }
		local on = {}
		for _, one in views():GetDescendants() do
			if one:IsA("Beam") and one.Enabled then
				table.insert(on, one)
			end
		end
		return on
	end

	it("comes out over Meadow when the shower is well on, and goes with it", function()
		goTo("Meadow", 10)
		expect(bands()).toEqual({})
		pass(10)
		expect(#bands()).toBe(#WeatherLooks.Rainbow.Colors)
		pass(41)
		expect(bands()).toEqual({})
	end)

	it("has none in Low, nor in the weather that comes after it", function()
		goTo("Meadow", 25)
		expect(#bands() > 0).toBe(true)
		pass(36)
		goTo("Swamp", 1)
		expect(bands()).toEqual({})
		goTo("Meadow", 25)
		ctx.WeatherView.setDetail("Low")
		pass(0.1)
		expect(bands()).toEqual({})
	end)
end)

describe("WeatherLooks", function()
	it("keeps within its particles, and within what a phone makes from one emitter", function()
		for _, look in WeatherLooks.Looks do
			local alive = 0
			for _, layer in look.Layers do
				expect(layer.Rate <= 100).toBe(true)
				alive += layer.Rate * layer.Copies * (layer.Lifetime.Min + layer.Lifetime.Max) / 2
			end
			expect(alive <= WeatherLooks.MaxAlive).toBe(true)
		end
	end)

	it("keeps the sky and the hour of its stage, which would jump", function()
		local Ambience = require(ReplicatedStorage.Shared.Config.Ambience)
		for stage, kind in Weather.Kinds do
			local own, wet = Ambience.Stages[stage], WeatherLooks.Looks[kind].Light
			expect(wet.Sky).toEqual(own.Sky)
			expect(wet.ClockTime).toBe(own.ClockTime)
			expect(wet.KeepsSky).toBe(true)
		end
	end)
end)
