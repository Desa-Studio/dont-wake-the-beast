--!strict
-- Assets: the only file that holds asset ids. Textures and icons are the team's own copies,
-- uploaded under the group (D44); no id of the kit's author is used. An empty id draws nothing,
-- and the pieces are finished without their images.
-- Step 1 of R001-T018 fills every id below, as "rbxassetid://<number>".

local TEXTURES: { [string]: string } = {
	-- A tile of studs, laid over the faces and the panels.
	Studs = "",
	-- Rays from a center, turning behind the icon of a slot.
	Sunburst = "",
	-- The header of a window that asks for `header = "image"`.
	Header = "",
	-- A square panel of studs per rarity, behind the icon of a slot.
	PanelCommon = "",
	PanelUncommon = "",
	PanelRare = "",
	PanelEpic = "",
	PanelLegendary = "",
	PanelMythic = "",
	PanelDivine = "",
	PanelCosmic = "",
}
table.freeze(TEXTURES)

-- While an id is empty, Icon draws a tile with the first letter of the name.
local ICONS: { [string]: string } = {
	Coin = "",
	Speed = "",
	Sleep = "",
	Capture = "",
	Sprint = "",
	Calm = "",
	Cart = "",
	Paw = "",
	Shop = "",
	Settings = "",
	Rebirth = "",
	Index = "",
	Lock = "",
	Check = "",
}
table.freeze(ICONS)

return table.freeze({
	Textures = TEXTURES,
	Icons = ICONS,
})
