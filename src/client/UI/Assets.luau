--!strict
-- Assets: the only file that holds asset ids. Textures and icons are the team's own copies,
-- uploaded under the group (D44); no id of the kit's author is used. An empty id draws nothing,
-- and the pieces are finished without their images.
-- The textures were drawn by the team (assets/ui, with the script that makes them) and uploaded
-- under the group on 2026-12-12. The icons are not drawn yet.

local TEXTURES: { [string]: string } = {
	-- A tile of studs, laid over the faces and the panels.
	Studs = "rbxassetid://112772574349214",
	-- Rays from a center, turning behind the icon of a slot.
	Sunburst = "rbxassetid://129851944857731",
	-- The header of a window that asks for `header = "image"`.
	Header = "rbxassetid://88506421989981",
	-- A square panel of studs per rarity, behind the icon of a slot.
	PanelCommon = "rbxassetid://84683795048134",
	PanelUncommon = "rbxassetid://73364082777027",
	PanelRare = "rbxassetid://97267176981367",
	PanelEpic = "rbxassetid://81891871923009",
	PanelLegendary = "rbxassetid://132754729076174",
	PanelMythic = "rbxassetid://85073245608161",
	PanelDivine = "rbxassetid://139234139682642",
	PanelCosmic = "rbxassetid://91103743771090",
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
