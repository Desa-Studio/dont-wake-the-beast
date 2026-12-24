--!strict
-- CartTheme: the views of the biomes in their window (R001-T064). It is a part of Theme, which hands it
-- on: a screen requires Theme. What the cart HUD takes is in ThemeHud.
local ThemeBiomes = require(script.Parent.ThemeBiomes)

local frozen = table.freeze

-- A gradient of two colors (0xRRGGBB), top to bottom.
local function scene(top: number, bottom: number): ColorSequence
	return ColorSequence.new(
		Color3.fromHex(string.format("%06X", top)),
		Color3.fromHex(string.format("%06X", bottom))
	)
end

-- The sky and the ground behind the view of each biome.
local SCENES: { [string]: ColorSequence } = {
	Meadow = scene(0xB2FF58, 0x34B012),
	Swamp = scene(0x62E0B0, 0x17614C),
	Canyon = scene(0xFFC45C, 0xD84E1C),
	Frost = scene(0xC4F4FF, 0x3A8CE0),
	Volcano = scene(0xFF6238, 0x561A34),
}
frozen(SCENES)

-- The views of the biomes: the colors behind each and its picture.
local Biomes = frozen({
	Scenes = SCENES,
	Portraits = ThemeBiomes.Portraits,
})

return frozen({ Biomes = Biomes })
