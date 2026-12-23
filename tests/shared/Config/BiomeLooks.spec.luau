--!strict
-- Tests for BiomeLooks and the pieces of each biome: every biome is dressed, and every hazard it has gets
-- a piece of its own (spec 003).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BiomeLooks = require(ReplicatedStorage.Shared.Config.BiomeLooks)
local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local Landmarks = require(ReplicatedStorage.Shared.Config.Landmarks)
local MapPieces = require(ReplicatedStorage.Shared.Config.MapPieces)
local LandmarkRules = require(ReplicatedStorage.Shared.Rules.LandmarkRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("BiomeLooks", function()
	it("dresses every biome of the map", function()
		for _, name in WorldLayout.biomes() do
			assert(BiomeLooks[name], `expected a look for {name}`)
			local field = LandmarkRules.field(name, Landmarks, MapPieces)
			expect({ name, #field > 50 }).toEqual({ name, true })
		end
	end)

	it("covers the rocks and the mud of each biome with pieces of the map", function()
		for name, config in Biomes do
			local look = BiomeLooks[name]
			expect({ name, #look.Rocks > 0 }).toEqual({ name, config.Rocks ~= nil })
			expect({ name, look.Mud ~= nil }).toEqual({ name, config.Mud ~= nil })
			for _, rock in look.Rocks do
				expect({ rock, MapPieces[rock] ~= nil }).toEqual({ rock, true })
			end
			local mud, zone = look.Mud, config.Mud
			if mud and zone then
				local size = MapPieces[mud].Size
				expect({ size.X, size.Z }).toEqual({ zone.Width, zone.Depth })
			end
		end
	end)

	it("lays by hand no piece that covers a hazard", function()
		-- An obstacle keeps a look that no ornament repeats (spec 003).
		local hazards: { [string]: boolean } = {}
		for _, look in BiomeLooks do
			for _, rock in look.Rocks do
				hazards[rock] = true
			end
			if look.Mud then
				hazards[look.Mud] = true
			end
		end
		for _, landmark in Landmarks do
			expect({ landmark.Piece, hazards[landmark.Piece] }).toEqual({ landmark.Piece, nil })
		end
	end)
end)
