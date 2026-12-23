--!strict
-- SpeciesLooks: how each species is drawn with blocks (decision D17, conflict C12): low poly, asleep
-- on its belly or curled up, with one trait that glows. A species with a creature of its own
-- (Config/Creatures) wears its blocks only with a mutation or until its meshes arrive. Lengths are
-- studs from the middle of the server's body: the ground is one stud under it and the front is -Z.
local BlockKit = require(script.Parent.BlockKit)
local Canyon = require(script.Canyon)
local Frost = require(script.Frost)
local Legendary = require(script.Legendary)
local Meadow = require(script.Meadow)
local Swamp = require(script.Swamp)
local Volcano = require(script.Volcano)

export type SpeciesLook = BlockKit.SpeciesLook

local SpeciesLooks: { [string]: SpeciesLook } = {}
for _, looks in { Meadow, Swamp, Canyon, Frost, Volcano, Legendary } do
	for id, look in looks do
		SpeciesLooks[id] = look
	end
end
table.freeze(SpeciesLooks)

return SpeciesLooks
