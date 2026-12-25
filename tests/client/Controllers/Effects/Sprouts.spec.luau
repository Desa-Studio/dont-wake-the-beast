--!strict
-- Tests for what a beast throws up as it comes out of the ground in front of the player.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local EffectLooks = require(ReplicatedStorage.Shared.Config.EffectLooks)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.Controllers.Effects.EffectSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local NEAR = Vector3.new(0, 0, -20)

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness, ctx = Steps.boot()
end)

afterEach(function()
	Steps.destroy()
end)

-- A beast of `species` born just now in front of the player.
local function born(species: string, stray: string?): Model
	local now = (ctx.deps.serverTime :: () -> number)()
	local model = ClientHarness.beast(harness, "Gone", NEAR, now)
	model:SetAttribute("Species", species)
	model:SetAttribute("Stray", stray)
	model:SetAttribute("State", "Sleeping")
	task.wait()
	Steps.wait(0.05)
	return model
end

describe("The pop of a beast that is born", function()
	it("has one look for each biome, and no particle of it stays", function()
		for biome in Biomes do
			local look = EffectLooks.Bursts[`{biome}Sprout`]
			expect(look).never.toBeNil()
			expect(look.Seconds <= 1.2).toBe(true)
			expect(look.ShowsInLow).toBe(false)
		end
	end)

	it("plays that of its biome, on the ground under it", function()
		local model = born("meadow_common")
		local body = model.PrimaryPart :: BasePart
		local playing = Steps.playing("MeadowSprout")
		expect(#playing).toBe(1)
		local ground = body.Position - Vector3.new(0, body.Size.Y / 2, 0)
		expect(Steps.near(playing[1].Position, ground, 1)).toBe(true)
	end)

	it("plays that of the biome a stray is in", function()
		expect(BeastRegistry.get("frost_common").biome).toBe("Frost")
		born("frost_common", "Meadow")
		expect(#Steps.playing("MeadowSprout")).toBe(1)
		expect(Steps.made("FrostSprout")).toEqual({})
	end)

	it("does not show in Low", function()
		ctx.Effects.setDetail("Low")
		born("meadow_common")
		expect(Steps.playing("MeadowSprout")).toEqual({})
	end)
end)
