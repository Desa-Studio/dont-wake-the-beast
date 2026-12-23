--!strict
-- Landmarks: every piece of the map that has a fixed place (spec 003), set after set. The server
-- makes solid what of them is (World/Solids) and each client draws them (LandmarkView and, in a field, BiomeView).
local Landmark = require(script.Parent.Parent.Types.Landmark)
local Base = require(script.Base)
local Canyon = require(script.Canyon)
local Frost = require(script.Frost)
local Meadow = require(script.Meadow)
local Swamp = require(script.Swamp)
local Volcano = require(script.Volcano)

local SETS: { { Landmark.Landmark } } = { Base, Meadow, Swamp, Canyon, Frost, Volcano }

local Landmarks: { Landmark.Landmark } = {}
for _, set in SETS do
	table.move(set, 1, #set, #Landmarks + 1, Landmarks)
end
table.freeze(Landmarks)

return Landmarks
