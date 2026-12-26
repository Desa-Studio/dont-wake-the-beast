--!strict
-- Tests for AmbienceView: the light changes with the stage, only here, and always gets to its end
-- (spec 003, T032).
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Ambience = require(ReplicatedStorage.Shared.Config.Ambience)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local HourSteps = require(ReplicatedStorage.Tests.client.GoldenHourSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local BRIGHTNESS = 2.1
local harness: ClientHarness.Harness
local air: Atmosphere
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	Lighting:ClearAllChildren()
	Lighting.Brightness = BRIGHTNESS
	Lighting.GlobalShadows = true
	air = Instance.new("Atmosphere")
	air.Haze = 0.6
	air.Parent = Lighting
	harness = ClientHarness.new()
	harness.lighting = Lighting
	harness.ownPosition = Vector3.new(0, 3, 0)
	ctx = ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
	Lighting:ClearAllChildren()
end)

local function inside(biome: string): Vector3
	return Vector3.new(0, 3, -(WorldLayout.biome(biome).start + 20))
end

-- The next night that is no Golden Moon, which has a light of its own.
local function nextDark(): NightRules.Moment
	local night = NightRules.at(harness.clock:now())
	while night.kind == "Golden" do
		night = NightRules.at((NightRules.spanOf(night.index + 1)))
	end
	return night
end

local function wait(seconds: number)
	for _ = 1, math.ceil(seconds * 20) do
		harness.frame:Fire(0.05)
	end
end

describe("AmbienceView", function()
	it("leaves the light of the place alone in the base", function()
		wait(3)
		expect(Lighting.Brightness).toBeCloseTo(BRIGHTNESS, 5)
		expect(air.Haze).toBeCloseTo(0.6, 5)
	end)

	it("turns to the light of a stage in its seconds, little by little", function()
		local swamp = Ambience.Stages.Swamp
		harness.ownPosition = inside("Swamp")
		wait(1.2)
		expect(swamp.Brightness == BRIGHTNESS).toBe(false)
		expect(Lighting.Brightness > math.min(BRIGHTNESS, swamp.Brightness)).toBe(true)
		expect(Lighting.Brightness < math.max(BRIGHTNESS, swamp.Brightness)).toBe(true)

		wait(Ambience.Seconds)
		expect(Lighting.Brightness).toBeCloseTo(swamp.Brightness, 5)
		expect(air.Haze).toBeCloseTo(swamp.Haze, 5)
		expect((Lighting:FindFirstChildOfClass("Sky") :: Sky).SkyboxUp).toBe(swamp.Sky.Up)
	end)

	it("comes back whole from a stage left at once", function()
		harness.ownPosition = inside("Swamp")
		wait(0.8)
		harness.ownPosition = Vector3.new(0, 3, 0)
		wait(Ambience.Seconds + 0.5)
		expect(Lighting.Brightness).toBeCloseTo(BRIGHTNESS, 5)
		expect(air.Haze).toBeCloseTo(0.6, 5)
	end)

	it("keeps the light it has while there is no character", function()
		harness.ownPosition = inside("Swamp")
		wait(Ambience.Seconds + 0.5)
		harness.ownPosition = nil
		wait(3)
		expect(Lighting.Brightness).toBeCloseTo(Ambience.Stages.Swamp.Brightness, 5)
	end)
end)

describe("AmbienceView at night", function()
	local night: NightRules.Moment

	beforeEach(function()
		night = nextDark()
	end)

	-- Brings the clock to `at`, and lets the light look where the player is.
	local function goTo(at: number)
		harness.clock:advance(at - harness.clock:now())
		wait(0.3)
	end

	local function stars(): number
		return (Lighting:FindFirstChildOfClass("Sky") :: Sky).StarCount
	end

	it("gets dark with stars, and at dawn has the light of the day again", function()
		goTo(night.startsAt + 10)
		expect(Lighting.Brightness).toBeCloseTo(Ambience.Night.Brightness, 5)
		expect(stars() > 0).toBe(true)

		goTo(night.endsAt + 5)
		expect(Lighting.Brightness).toBeCloseTo(BRIGHTNESS, 5)
		expect(air.Haze).toBeCloseTo(0.6, 5)
		expect(stars()).toBe(0)
	end)

	it("gets dark at the end of the map after the plaza", function()
		goTo(night.startsAt + 1.2)
		expect(Lighting.Brightness).toBeCloseTo(Ambience.Night.Brightness, 5)
		harness.ownPosition = inside("Volcano")
		wait(0.3)
		-- There the sun is still up, on its way from that of the place the player was in.
		expect(Lighting.ClockTime > 6).toBe(true)
	end)

	it("comes back to the light of the stage the player walked into at night", function()
		goTo(night.startsAt + 10)
		harness.ownPosition = inside("Swamp")
		wait(Ambience.Seconds + 0.5)
		expect(Lighting.Brightness).toBeCloseTo(Ambience.Night.Brightness, 5)
		goTo(night.endsAt + 5)
		expect(Lighting.Brightness).toBeCloseTo(Ambience.Stages.Swamp.Brightness, 5)
	end)
end)

describe("AmbienceView in the warning", function()
	it("turns violet under the same sun and the same sky", function()
		harness.ownPosition = inside("Swamp")
		wait(Ambience.Seconds + 0.5)
		local night = NightRules.at(harness.clock:now())
		harness.clock:advance(night.startsAt - 0.2 - harness.clock:now())
		wait(0.1)
		local swamp = Ambience.Stages.Swamp
		expect(Lighting.ClockTime).toBeCloseTo(swamp.ClockTime, 4)
		expect((Lighting:FindFirstChildOfClass("Sky") :: Sky).SkyboxUp).toBe(swamp.Sky.Up)
		expect(math.abs(air.Color.B - Ambience.Dusk.Air.B) < 0.05).toBe(true)
	end)
end)

describe("AmbienceView and a Golden Moon", function()
	it("does not give a Golden Moon away before it falls", function()
		local index = NightRules.at(harness.clock:now()).index
		while NightRules.kindOf(index) ~= "Golden" do
			index += 1
		end
		local startsAt = NightRules.spanOf(index)
		harness.clock:advance(startsAt - 1 - harness.clock:now())
		wait(0.3)
		local dusk = NightRules.dusk(NightRules.at(harness.clock:now()))
		local expected = BRIGHTNESS + (Ambience.Dusk.Brightness - BRIGHTNESS) * dusk
		expect(Lighting.Brightness).toBeCloseTo(expected, 2)
		harness.clock:advance(startsAt + 10 - harness.clock:now())
		wait(0.3)
		expect(Lighting.Brightness).toBeCloseTo(Ambience.GoldenNight.Brightness, 4)
	end)
end)

describe("AmbienceView with layers", function()
	-- A light to lay over the place: that of `biome`.
	local function lay(name: string, biome: string, share: number)
		ctx.AmbienceView.setLayer(name :: any, Ambience.Stages[biome], share)
		wait(0.1)
	end

	it("lays the light of who asks over that of the place, as much as they ask", function()
		lay("weather", "Swamp", 0.5)
		local swamp = Ambience.Stages.Swamp.Brightness
		expect(Lighting.Brightness).toBeCloseTo((BRIGHTNESS + swamp) / 2, 4)
		lay("weather", "Swamp", 1)
		expect(Lighting.Brightness).toBeCloseTo(swamp, 4)
		ctx.AmbienceView.setLayer("weather", nil, 0)
		wait(0.1)
		expect(Lighting.Brightness).toBeCloseTo(BRIGHTNESS, 4)
	end)

	it("has the giant over the weather whoever came last, and the night over both", function()
		lay("giant", "Volcano", 1)
		lay("weather", "Meadow", 1)
		expect(Lighting.Brightness).toBeCloseTo(Ambience.Stages.Volcano.Brightness, 4)
		local night = nextDark()
		harness.clock:advance(night.startsAt + 10 - harness.clock:now())
		wait(0.3)
		expect(Lighting.Brightness).toBeCloseTo(Ambience.Night.Brightness, 4)
	end)
end)

describe("AmbienceView with the omen of a Shadow", function()
	it("has it over the weather and the giant, and nothing of it at night", function()
		ctx.AmbienceView.setLayer("omen", Ambience.Stages.Volcano, 1)
		ctx.AmbienceView.setLayer("giant", Ambience.Stages.Swamp, 1)
		wait(0.1)
		expect(Lighting.Brightness).toBeCloseTo(Ambience.Stages.Volcano.Brightness, 4)
		local night = nextDark()
		harness.clock:advance(night.startsAt + 10 - harness.clock:now())
		wait(0.3)
		expect(Lighting.Brightness).toBeCloseTo(Ambience.Night.Brightness, 4)
	end)
end)

-- All that the light writes, as it is on the place now, by the names of Config/Ambience.
local function written(): { [string]: any }
	local grade = Lighting:FindFirstChildOfClass("ColorCorrectionEffect") :: ColorCorrectionEffect
	local sky = Lighting:FindFirstChildOfClass("Sky") :: Sky
	return {
		ClockTime = Lighting.ClockTime,
		Brightness = Lighting.Brightness,
		Ambient = Lighting.Ambient,
		OutdoorAmbient = Lighting.OutdoorAmbient,
		Shift = Lighting.ColorShift_Top,
		Density = air.Density,
		Haze = air.Haze,
		Air = air.Color,
		Decay = air.Decay,
		Tint = grade.TintColor,
		Saturation = grade.Saturation,
		Stars = sky.StarCount,
	}
end

-- The names of what is on the place and is not that of `look`.
local function strays(look: Ambience.Ambience): { string }
	local found: { string } = {}
	local wanted = look :: any
	for name, value in pairs(written()) do
		local other = wanted[name]
		local isSame = if typeof(value) == "Color3"
			then (value :: Color3):ToHex() == (other :: Color3):ToHex()
			else math.abs(value - other) < 1e-3
		if not isSame then
			table.insert(found, name)
		end
	end
	return found
end

describe("AmbienceView in the middle of a night", function()
	-- Brings the clock to the middle of the next night that is `kind`.
	local function goTo(kind: NightRules.Kind)
		local index = NightRules.at(harness.clock:now()).index
		while NightRules.kindOf(index) ~= kind do
			index += 1
		end
		harness.clock:advance((NightRules.spanOf(index)) + 10 - harness.clock:now())
		wait(0.3)
	end

	it("is that of its night alone, whatever weather, giant or omen there is", function()
		local over: { [string]: string } = { weather = "Frost", giant = "Volcano", omen = "Swamp" }
		for name, biome in pairs(over) do
			ctx.AmbienceView.setLayer(name :: any, Ambience.Stages[biome], 1)
		end
		local looks: { [NightRules.Kind]: Ambience.Ambience } =
			{ Normal = Ambience.Night, Golden = Ambience.GoldenNight, Long = Ambience.Night }
		for kind, look in pairs(looks) do
			goTo(kind)
			expect({ [kind :: string] = strays(look) }).toEqual({ [kind :: string] = {} })
		end
	end)

	it("bathes all in gold in a Golden Moon: the shade, the air and what is far", function()
		goTo("Golden")
		local light = written()
		for _, name in { "Ambient", "OutdoorAmbient", "Air", "Decay" } do
			local color: Color3 = light[name]
			expect({ name, color.R - color.B > 0.2 }).toEqual({ name, true })
		end
	end)
end)

describe("AmbienceView and the detail", function()
	it("has no shadows with the effects at their lowest, and has them again after", function()
		ctx.AmbienceView.setDetail("Low")
		expect(Lighting.GlobalShadows).toBe(false)
		ctx.AmbienceView.setDetail("High")
		expect(Lighting.GlobalShadows).toBe(true)
	end)

	it("has the light of the Golden Hour all through it, with the fewest effects too", function()
		local Looks = require(ReplicatedStorage.Shared.Config.GoldenHourLooks)
		for _, detail in { "High", "Low" } do
			ctx.NightView.setDetail(detail :: any)
			HourSteps.switch(harness, false)
			HourSteps.goTo(harness, 100)
			HourSteps.run(harness, Looks.FadeSeconds + 0.2)
			local usual = Lighting.OutdoorAmbient
			HourSteps.switch(harness, true)
			HourSteps.run(harness, Looks.FadeSeconds + 0.2)
			local golden = usual:Lerp(Looks.Light.OutdoorAmbient, Looks.Share)
			expect(Lighting.OutdoorAmbient.R).toBeCloseTo(golden.R, 1)
			expect(Lighting.OutdoorAmbient.B).toBeCloseTo(golden.B, 1)
			expect(Lighting.OutdoorAmbient).never.toEqual(usual)
			local sky = Lighting:FindFirstChildOfClass("Sky") :: Sky
			expect(sky.SkyboxUp).toBe(Looks.Light.Sky.Up)
		end
	end)

	it("has no shadows from the start on a slow device", function()
		ClientHarness.destroy(harness)
		jest.resetModules()
		harness = ClientHarness.new()
		harness.lighting = Lighting
		harness.savedQuality = 1
		ctx = ClientHarness.boot(harness)

		expect(ctx.SettingsControls.detail()).toBe("Low")
		expect(Lighting.GlobalShadows).toBe(false)
	end)
end)
