--!strict
-- Tests for Sheets: an emitter wears the frames of a sheet once it is uploaded, and until then it stays with
-- the texture that ships inside Roblox, whole (spec 007, V1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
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
		-- Reason: a look is frozen and read only; this is one of the game with another sheet.
		local look = table.clone(WonderLooks.Gleams.Golden[1]) :: any
		look.Sheet = sheet(OURS)
		expect(Specks.build(look).Texture).toBe(OURS)
	end)
end)

-- Every sheet that the rows of `looks` name.
-- Reason: the rows of WonderLooks and those of EffectLooks have in common only their sheet.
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
		-- Reason: a record of fixed fields is not to be gone over but as a plain table.
		for name, one in ParticleSheets :: any do
			local texture = one.Texture
			local isGood = texture == nil or string.match(texture, "^rbxassetid://%d+$") ~= nil
			expect({ name, isGood } :: { any }).toEqual({ name, true } :: { any })
		end
	end)
end)
