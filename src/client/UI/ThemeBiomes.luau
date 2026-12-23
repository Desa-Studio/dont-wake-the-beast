--!strict
-- ThemeBiomes: the views of the biomes on the cards of their panel: each stage as it is in the game, with
-- its giant or its skull. A part of Theme, which hands it on in Theme.Biomes: a screen requires Theme.

local PORTRAITS: { [string]: string } = {
	Meadow = "rbxassetid://80939691233839",
	Swamp = "rbxassetid://70466176306462",
	Canyon = "rbxassetid://77888136860840",
	Frost = "rbxassetid://92537363890896",
	Volcano = "rbxassetid://71874586416493",
}
table.freeze(PORTRAITS)

return table.freeze({ Portraits = PORTRAITS })
