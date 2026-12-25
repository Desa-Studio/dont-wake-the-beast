--!strict
-- Tests for Ambience: the lights that a change of those of the day must leave as they are. The gold of the
-- Golden Moon was lost once to a change that nobody looked at again (spec 008, T8).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Ambience = require(ReplicatedStorage.Shared.Config.Ambience)
local GiantLooks = require(ReplicatedStorage.Shared.Config.GiantLooks)
local OmenLight = require(ReplicatedStorage.Shared.Config.OmenLight)
local WeatherLooks = require(ReplicatedStorage.Shared.Config.WeatherLooks)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

type Light = Ambience.Ambience

-- What makes the shade and the sun of `light`, and how vivid it is, in one line.
local function numbersOf(light: Light): string
	local ambient, outdoor, shift = light.Ambient, light.OutdoorAmbient, light.Shift
	return string.format(
		"%.2f | %.2f %.2f %.2f | %.2f %.2f %.2f | %.2f %.2f %.2f | %.2f %.2f %.2f",
		light.Brightness,
		ambient.R,
		ambient.G,
		ambient.B,
		outdoor.R,
		outdoor.G,
		outdoor.B,
		shift.R,
		shift.G,
		shift.B,
		light.Density,
		light.Haze,
		light.Saturation
	)
end

-- How far `color` is from a grey, from 0 to 1.
local function saturationOf(color: Color3): number
	local _, saturation = color:ToHSV()
	return saturation
end

describe("Ambience by day", function()
	-- The beasts have no texture: only the light tells their faces apart. In grey, or as neutral as the
	-- sun, the shade looks like dirt.
	it("has shade with a colour and a warm sun over it in every stage", function()
		for name, light in Ambience.Stages do
			expect({ name, saturationOf(light.OutdoorAmbient) >= 0.25 }).toEqual({ name, true })
			expect({ name, saturationOf(light.Ambient) >= 0.25 }).toEqual({ name, true })
			expect({ name, light.Shift.R - light.Shift.B >= 0.2 }).toEqual({ name, true })
			-- Under this the sun does not beat a shade like theirs.
			expect({ name, light.Brightness >= 2.6 }).toEqual({ name, true })
		end
	end)
end)

describe("Ambience", function()
	it("keeps the lights of the night, of its warning and of the Golden Moon", function()
		expect({
			Dusk = numbersOf(Ambience.Dusk),
			Night = numbersOf(Ambience.Night),
			Golden = numbersOf(Ambience.GoldenNight),
		}).toEqual({
			Dusk = "2.00 | 0.46 0.40 0.62 | 0.50 0.42 0.70 | 0.06 0.00 0.06 | 0.34 2.00 0.10",
			Night = "2.60 | 0.52 0.52 0.78 | 0.58 0.60 0.92 | 0.00 0.00 0.04 | 0.30 2.00 0.12",
			Golden = "2.80 | 0.72 0.58 0.50 | 0.86 0.68 0.56 | 0.10 0.06 0.00 | 0.32 2.20 0.12",
		})
	end)

	-- They are made from the light of Meadow (Config/GiantLooks).
	it("keeps the lights of the Giant", function()
		local lights = { Waking = numbersOf(GiantLooks.Light) }
		for ending, wave in GiantLooks.Waves do
			lights[ending] = numbersOf(wave.Light)
		end
		expect(lights).toEqual({
			Waking = "1.70 | 0.50 0.34 0.34 | 0.58 0.38 0.34 | 0.16 0.06 0.00 | 0.34 1.80 0.06",
			Calmed = "3.10 | 0.60 0.48 0.40 | 0.66 0.52 0.44 | 0.20 0.12 0.00 | 0.24 1.30 0.06",
			Sneezed = "2.20 | 0.46 0.44 0.38 | 0.52 0.48 0.40 | 0.08 0.05 0.00 | 0.44 2.60 0.06",
		})
	end)

	-- They take from the light of their stage what they do not say (Config/WeatherLooks).
	it("keeps the lights of the weathers and of the omen", function()
		local lights = { Omen = numbersOf(OmenLight) }
		for kind, look in WeatherLooks.Looks do
			lights[kind] = numbersOf(look.Light)
		end
		expect(lights).toEqual({
			Omen = "2.20 | 0.52 0.44 0.78 | 0.56 0.46 0.88 | 0.02 0.00 0.05 | 0.34 2.20 0.00",
			Shower = "3.00 | 0.40 0.42 0.44 | 0.46 0.49 0.52 | 0.12 0.08 0.02 | 0.24 1.70 0.10",
			Rain = "1.50 | 0.34 0.40 0.42 | 0.38 0.45 0.47 | 0.00 0.01 0.02 | 0.36 2.40 -0.04",
			Sandstorm = "2.20 | 0.42 0.36 0.34 | 0.50 0.42 0.38 | 0.12 0.05 0.00 | 0.34 2.40 0.02",
			Blizzard = "1.60 | 0.38 0.42 0.52 | 0.42 0.48 0.60 | 0.00 0.01 0.04 | 0.36 2.20 -0.04",
			Ashfall = "1.70 | 0.52 0.42 0.48 | 0.62 0.50 0.56 | 0.18 0.06 0.00 | 0.35 2.10 0.00",
		})
	end)
end)
