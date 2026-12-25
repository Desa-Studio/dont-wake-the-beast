--!strict
-- Assets: the only file that holds asset ids. Textures and icons are the team's own copies,
-- uploaded under the group (D44); no id of the kit's author is used. An empty id draws nothing,
-- and the pieces are finished without their images.
-- The textures were drawn by the team (assets/ui, with the script that makes them) and uploaded
-- under the group on 2026-12-12. The trip icons (Sleep, Sprint, Calm, Reach, Tight, Heavy, Help)
-- were drawn by the team the same way and uploaded on 2026-12-13. The economy icons of R001-T042
-- (Coin, Upgrades, Feeder, SoftGrip, Paw, Lock, Check) were drawn on 2026-12-13 and wait to be
-- uploaded; the rest are not drawn yet. The progress icons of R001-T055 (Speed, Rebirth, Treadmill,
-- EnergyDrink) were drawn on 2026-12-13 and wait to be uploaded: each says which file goes.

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

-- While an id is empty, Icon draws the figure Primitives/Glyph has for the name or, without one, a
-- tile with its first letter.
local ICONS: { [string]: string } = {
	-- R001-T042: the economy HUD and panels, drawn by assets/ui/make-icons.ps1.
	Coin = "rbxassetid://125655748358833",
	Upgrades = "rbxassetid://82661825144513",
	Feeder = "rbxassetid://76361654800125",
	SoftGrip = "rbxassetid://82062886396664",
	-- End of R001-T042; Paw, Lock and Check below are drawn by it too.
	-- R001-T055: the progress HUD and the rebirth panel, drawn by assets/ui/make-icons.ps1.
	Speed = "rbxassetid://98134486531157",
	Sleep = "rbxassetid://120634784226196",
	Capture = "",
	Sprint = "rbxassetid://78275656657765",
	Calm = "rbxassetid://110467313817951",
	-- R001-T064: Cart, the biomes and the Legendary (R001-T067) are Glyph figures until
	-- somebody draws and uploads their images.
	Cart = "",
	Meadow = "",
	Swamp = "",
	Canyon = "",
	Frost = "",
	Volcano = "",
	Legendary = "",
	Paw = "rbxassetid://78887368177384",
	Shop = "",
	-- R001-T119: Settings, More and Index are Glyph figures until somebody uploads their images.
	Settings = "",
	-- R001-T110: the three rows of the settings, Glyph figures too.
	Sound = "",
	Music = "",
	Sparkles = "",
	-- The gifts (spec 007, I1), a Glyph figure too.
	Gift = "",
	More = "",
	Rebirth = "rbxassetid://111359991876853",
	Index = "",
	Lock = "rbxassetid://86211443599412",
	Check = "rbxassetid://100537534429968",
	-- The weight mark over a sleeping beast: it reaches home asleep, just in time or too heavy.
	Reach = "rbxassetid://75919921121731",
	Tight = "rbxassetid://75863697092770",
	Heavy = "rbxassetid://126614664224236",
	-- Calm offered to another carrier.
	Help = "rbxassetid://95988917633350",
	-- R001-T055: the Train and Stop prompt and the reward of a rebirth.
	Treadmill = "rbxassetid://106935310089306",
	-- R001-T055: the Energy Drink button.
	EnergyDrink = "rbxassetid://75362174183374",
	-- R001-T082: one per row of Config/Shop, by its Icon, drawn by assets/ui/make-icons.ps1 as
	-- icon-<name in lower case>.png, like that of Shop above; they wait to be uploaded.
	SpeedX2 = "",
	SpeedX4 = "",
	SpeedX8 = "",
	SpeedX16 = "",
	SpeedX32 = "",
	SpeedX64 = "",
	SpeedX128 = "",
	SpeedX256 = "",
	DoubleCoins = "",
	AutoCollect = "",
	Vip = "",
	CoinsSmall = "",
	CoinsMedium = "",
	CoinsLarge = "",
	CalmRefill = "",
	InstantRepair = "",
	SecondChance = "",
}
table.freeze(ICONS)

-- The sounds of the game, which Audio plays as Config/Sounds says: one id per row there. All are
-- published by Roblox or its licensed partners, but Bump (decision D102); assets/audio/README.md says
-- where each comes from. While an id is empty, that sound stays silent.
local SOUNDS: { [string]: string } = {
	-- A beast that breathes in, snorts and breathes out.
	Snore = "rbxassetid://9114663565",
	-- The short grumble of a tiny creature.
	Restless = "rbxassetid://9125596077",
	-- A short comic thud.
	Bump = "rbxassetid://3765689841",
	-- A comic grumble.
	Tantrum = "rbxassetid://9125475729",
	-- A cute pop.
	Capture = "rbxassetid://15675055424",
	-- A light-hearted little tune.
	Deliver = "rbxassetid://9040173538",
	Coins = "rbxassetid://127645268874265",
	-- A metal cart that rolls and rattles.
	CartOut = "rbxassetid://9116537308",
	-- Something big and wooden, set down.
	CartPark = "rbxassetid://9113769181",
	-- Wood that cracks, and wood that breaks.
	CageLow = "rbxassetid://9120826936",
	CartBreak = "rbxassetid://9120957493",
	-- The ratchety motor of a toy.
	Treadmill = "rbxassetid://9126137119",
	-- Short shimmering boinks.
	Upgrade = "rbxassetid://9116421639",
	Rebirth = "rbxassetid://1839894584",
	Purchase = "rbxassetid://17208380755",
	-- The right answer of a game show.
	Rescue = "rbxassetid://1839997962",
	Reward = "rbxassetid://9048777613",
	-- A sparkling run upwards.
	Legendary = "rbxassetid://1841173394",
	-- A bouncy hit.
	Unlock = "rbxassetid://9040476898",
	Click = "rbxassetid://15675032796",
	-- A low whistle.
	Refused = "rbxassetid://15675062723",
	-- Soft plucked strings, piano and bells, for a bit over two minutes.
	Music = "rbxassetid://9040170935",
}
table.freeze(SOUNDS)

return table.freeze({
	Textures = TEXTURES,
	Icons = ICONS,
	Sounds = SOUNDS,
})
