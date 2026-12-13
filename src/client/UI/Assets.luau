--!strict
-- Assets: the only file that holds asset ids. Textures and icons are the team's own copies,
-- uploaded under the group (D44); no id of the kit's author is used. An empty id draws nothing,
-- and the pieces are finished without their images.
-- The textures were drawn by the team (assets/ui, with the script that makes them) and uploaded
-- under the group on 2026-12-12. The trip icons (Sleep, Sprint, Calm, Reach, Tight, Heavy, Help)
-- were drawn by the team the same way and uploaded on 2026-12-13. The economy icons of R001-T042
-- (Coin, Upgrades, Feeder, SoftGrip, Paw, Lock, Check) were drawn on 2026-12-13 and wait to be
-- uploaded; the rest are not drawn yet.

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
	-- R001-T042: the economy HUD and panels. Drawn by assets/ui/make-icons.ps1, not uploaded yet.
	-- Upload: assets/ui/icon-coin.png
	Coin = "",
	-- Upload: assets/ui/icon-upgrades.png
	Upgrades = "",
	-- Upload: assets/ui/icon-feeder.png
	Feeder = "",
	-- Upload: assets/ui/icon-softgrip.png
	SoftGrip = "",
	-- End of R001-T042; Paw, Lock and Check below are drawn by it too.
	Speed = "",
	Sleep = "rbxassetid://120634784226196",
	Capture = "",
	Sprint = "rbxassetid://78275656657765",
	Calm = "rbxassetid://110467313817951",
	Cart = "",
	-- Upload: assets/ui/icon-paw.png (R001-T042)
	Paw = "",
	Shop = "",
	Settings = "",
	Rebirth = "",
	Index = "",
	-- Upload: assets/ui/icon-lock.png (R001-T042)
	Lock = "",
	-- Upload: assets/ui/icon-check.png (R001-T042)
	Check = "",
	-- The weight mark over a sleeping beast: it reaches home asleep, just in time or too heavy.
	Reach = "rbxassetid://75919921121731",
	Tight = "rbxassetid://75863697092770",
	Heavy = "rbxassetid://126614664224236",
	-- Calm offered to another carrier.
	Help = "rbxassetid://95988917633350",
}
table.freeze(ICONS)

-- The sounds of the trip, which Audio plays; assets/audio/README.md says where each comes from.
-- While an id is empty, that sound stays silent.
local SOUNDS: { [string]: string } = {
	-- A short comic thud, on each bump of the trip.
	Bump = "rbxassetid://3765689841",
	-- A comic grumble, when a carried beast gets away awake.
	Tantrum = "rbxassetid://9125475729",
}
table.freeze(SOUNDS)

return table.freeze({
	Textures = TEXTURES,
	Icons = ICONS,
	Sounds = SOUNDS,
})
