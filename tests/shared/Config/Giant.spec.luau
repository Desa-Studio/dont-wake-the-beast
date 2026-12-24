--!strict
-- Tests for Config/Giant and Config/GiantLooks: a character can stand on each place where a giant is
-- calmed, and each giant has a face of pieces that the map has (spec 007, G1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Giant)
local EffectLooks = require(ReplicatedStorage.Shared.Config.EffectLooks)
local GiantLooks = require(ReplicatedStorage.Shared.Config.GiantLooks)
local Landmarks = require(ReplicatedStorage.Shared.Config.Landmarks)
local MapPieces = require(ReplicatedStorage.Shared.Config.MapPieces)
local LandmarkRules = require(ReplicatedStorage.Shared.Rules.LandmarkRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- How much ground a character needs round the middle of a light.
local BODY = 2

describe("Config/Giant", function()
	it("has every light on open ground of the map, clear of what is solid", function()
		local solids = LandmarkRules.solids(nil, Landmarks, MapPieces)
		local blocked: { string } = {}
		for name, place in Config.Places do
			for index, spot in place.Spots do
				local point = { x = spot.X, z = spot.Y }
				if not WorldLayout.isInside(point) then
					table.insert(blocked, `{name} {index}: outside`)
				end
				for _, zone in solids do
					local size = { x = zone.size.x + 2 * BODY, z = zone.size.z + 2 * BODY }
					if WorldLayout.inRectangle(point, zone.center, size) then
						table.insert(
							blocked,
							`{name} {index}: inside {zone.center.x}, {zone.center.z}`
						)
					end
				end
			end
		end
		expect(blocked).toEqual({})
	end)

	it("covers the screen with neither ending more than a flash may", function()
		for ending, wave in GiantLooks.Waves do
			local covers = 1 - math.min(wave.Veil, wave.CrestFade)
			local most = EffectLooks.Flash.Opacity
			expect({ ending, covers <= most }).toEqual({ ending, true })
		end
	end)

	it("gives each giant a face made of pieces of the map", function()
		local placed: { [string]: boolean } = {}
		for _, landmark in Landmarks do
			placed[landmark.Piece] = true
		end
		for name, place in Config.Places do
			local face = GiantLooks.Faces[name]
			expect(face.Pieces[1]).toBe(place.Piece)
			for _, piece in face.Pieces do
				expect({ piece, placed[piece] }).toEqual({ piece, true })
			end
		end
	end)
end)
