--!strict
-- BiomeLooks: how each biome is dressed: the tones of its ground, what grows inside its strip and
-- what stands past its walls (R001-T069). Only the clients draw it (Controllers/BiomeView) and it is
-- only to be seen. The colour of the ground is in Config/Biomes.
local Decor = require(script.Parent.Parent.Types.Decor)
local Canyon = require(script.Canyon)
local Meadow = require(script.Meadow)
local Swamp = require(script.Swamp)

export type BiomeLook = Decor.BiomeLook

-- Freezes `value` and every table inside it, so the look of a biome is written plainly.
local function frozen(value: unknown)
	if type(value) == "table" and not table.isfrozen(value) then
		for _, inside in value :: { [unknown]: unknown } do
			frozen(inside)
		end
		table.freeze(value)
	end
end

local BiomeLooks: { [string]: BiomeLook } = {
	Meadow = Meadow,
	Swamp = Swamp,
	Canyon = Canyon,
}
frozen(BiomeLooks)

return BiomeLooks
