--!strict
-- MapPieces: every piece of the voxel map (spec 003), by its name. Each set comes from `mapgen/`.
local MapPiece = require(script.Parent.Parent.Types.MapPiece)
local Base = require(script.Base)
local Canyon = require(script.Canyon)
local Frost = require(script.Frost)
local Hazards = require(script.Hazards)
local Meadow = require(script.Meadow)
local Plots = require(script.Plots)
local Swamp = require(script.Swamp)
local Volcano = require(script.Volcano)

local SETS = { Base, Meadow, Swamp, Canyon, Frost, Volcano, Hazards, Plots }

local MapPieces: { [string]: MapPiece.MapPiece } = {}
for _, set in SETS do
	for name, piece in set do
		assert(MapPieces[name] == nil, `two pieces of the map are named {name}`)
		MapPieces[name] = piece
	end
end
table.freeze(MapPieces)

return MapPieces
