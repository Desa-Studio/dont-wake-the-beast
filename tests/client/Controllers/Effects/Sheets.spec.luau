--!strict
-- Tests for Sheets: an emitter wears the frames of a sheet once it is uploaded, and until then it stays with
-- the texture that ships inside Roblox, whole (spec 007, V1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Figures = require(StarterPlayer.StarterPlayerScripts.Client.Controllers.Effects.Figures)
local Sheets = require(StarterPlayer.StarterPlayerScripts.Client.Controllers.Effects.Sheets)
local Specks = require(StarterPlayer.StarterPlayerScripts.Client.Controllers.Effects.Specks)
local EffectLooks = require(ReplicatedStorage.Shared.Config.EffectLooks)
local ParticleSheets = require(ReplicatedStorage.Shared.Config.ParticleSheets)
local WonderLooks = require(ReplicatedStorage.Shared.Config.WonderLooks)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local OURS, ROBLOX = "rbxassetid://123", "rbxasset://textures/particles/sparkles_main.dds"

local function sheet(texture: string?): ParticleSheets.Sheet
	return {
		Texture = texture,
		Mode = Enum.ParticleFlipbookMode.Loop,
		PerSecond = NumberRange.new(12),
		StartsAnywhere = true,
		Rotation = NumberRange.new(-20, 20),
		Spin = NumberRange.new(-15, 15),
	}
end

local function emitterOf(texture: string): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = texture
	emitter.Rotation = NumberRange.new(0, 360)
	return emitter
end

describe("Sheets", function()
	it("has an emitter play the frames of an uploaded sheet", function()
		local emitter = emitterOf(ROBLOX)
		Sheets.wear(emitter, sheet(OURS))
		expect({
			emitter.Texture,
			emitter.FlipbookLayout,
			emitter.FlipbookMode,
			emitter.FlipbookFramerate,
			emitter.FlipbookStartRandom,
			emitter.Rotation,
			emitter.RotSpeed,
		} :: { any }).toEqual({
			OURS,
			Enum.ParticleFlipbookLayout.Grid4x4,
			Enum.ParticleFlipbookMode.Loop,
			NumberRange.new(12),
			true,
			NumberRange.new(-20, 20),
			NumberRange.new(-15, 15),
		} :: { any })
	end)

	-- With the grid on, the engine would show a sixteenth of it.
	it("leaves the texture of Roblox whole while the sheet is not uploaded", function()
		local emitter = emitterOf(ROBLOX)
		Sheets.wear(emitter, sheet(nil))
		expect({ emitter.Texture, emitter.FlipbookLayout, emitter.Rotation } :: { any }).toEqual({
			ROBLOX,
			Enum.ParticleFlipbookLayout.None,
			NumberRange.new(0, 360),
		} :: { any })
	end)

	it("leaves an emitter without a sheet as it is", function()
		local emitter = emitterOf(ROBLOX)
		Sheets.wear(emitter, nil)
		expect(emitter.Texture).toBe(ROBLOX)
	end)

	it("dresses the specks of a beast", function()
		local look = table.clone(WonderLooks.Gleams.Golden[1]) :: any
		look.Sheet = sheet(OURS)
		expect(Specks.build(look).Texture).toBe(OURS)
	end)
end)

-- Every sheet that the rows of `looks` name.
local function sheetsOf(looks: { any }): { [ParticleSheets.Sheet]: boolean }
	local found = {}
	for _, look in looks do
		if look.Sheet then
			found[look.Sheet] = true
		end
	end
	return found
end

describe("The looks", function()
	local sheets: { [string]: { name: string, sheet: ParticleSheets.Sheet } } = {
		Golden = { name = "Star", sheet = ParticleSheets.Star },
		Crystal = { name = "Shard", sheet = ParticleSheets.Shard },
		Shadow = { name = "Smoke", sheet = ParticleSheets.Smoke },
	}
	for mutation, wanted in sheets do
		it(`give a {mutation} the {wanted.name}, asleep, in the pen and as it bursts`, function()
			for _, looks in
				{
					WonderLooks.Gleams[mutation],
					WonderLooks.Auras[mutation].Specks,
					EffectLooks.Bursts[`{mutation}Burst`].Particles,
				} :: { any }
			do
				expect(sheetsOf(looks)).toEqual({ [wanted.sheet] = true })
			end
		end)
	end

	it("name only sheets that Roblox can load", function()
		for name, one in ParticleSheets :: any do
			local texture = one.Texture
			local isGood = texture == nil or string.match(texture, "^rbxassetid://%d+$") ~= nil
			expect({ name, isGood } :: { any }).toEqual({ name, true } :: { any })
		end
	end)
end)

-- How far the wave of these runs, and its color.
local STUDS = 20
local COLOR = Color3.fromRGB(110, 220, 255)

-- A wave a third of the way through, with as much of it as `detail` shows.
local function waveIn(detail: "High" | "Low"): (Part, any)
	local spot = Instance.new("Part")
	local figure = Figures.build("Wave")
	figure.setDetail(detail)
	figure.start(spot, { size = STUDS, color = COLOR, seconds = 1.2 })
	figure.step(0.35, spot.CFrame, Vector3.zero)
	return spot, figure
end

-- How many arcs are seen of the light ring, in the color of the burst, and of the dark one.
local function arcsOf(spot: Part): { light: number, dark: number }
	local light, dark = 0, 0
	for _, one in spot:GetDescendants() do
		if one:IsA("CylinderHandleAdornment") and one.Visible then
			if one.Color3 == COLOR then
				light += 1
			else
				dark += 1
			end
		end
	end
	return { light = light, dark = dark }
end

local function paintedOf(spot: Part): ParticleEmitter?
	return spot:FindFirstChildWhichIsA("ParticleEmitter", true)
end

describe("The wave of a burst", function()
	it("is painted, over the dark ring, as wide as it has to run", function()
		local spot = waveIn("High")
		local painted = paintedOf(spot)
		expect(painted).toBeDefined()
		assert(painted, "expected a painted ring")
		local points = painted.Size.Keypoints
		local wide = points[#points].Value
		expect({ painted.Texture, wide >= 2 * STUDS, wide <= 2.5 * STUDS } :: { any }).toEqual({
			ParticleSheets.Ring.Texture,
			true,
			true,
		} :: { any })
		expect(arcsOf(spot)).toEqual({ light = 0, dark = 3 })
	end)

	it("is of plain arcs in Low, where no particle shows", function()
		local spot = waveIn("Low")
		expect(paintedOf(spot)).toBeUndefined()
		expect(arcsOf(spot)).toEqual({ light = 3, dark = 3 })
	end)

	it("goes on in plain arcs when the player asks for Low halfway", function()
		local spot, figure = waveIn("High")
		figure.setDetail("Low")
		figure.step(0.4, spot.CFrame, Vector3.zero)
		expect(arcsOf(spot).light).toBe(3)
	end)
end)
