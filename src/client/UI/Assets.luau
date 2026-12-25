--!strict
-- Assets: the only file that holds asset ids. Textures and icons are the team's own copies,
-- uploaded under the group (D44); no id of the kit's author is used. An empty id draws nothing,
-- and the pieces are finished without their images.
-- The textures were drawn by the team (assets/ui, with the script that makes them) and uploaded
-- under the group on 2026-12-12.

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

-- The icons, each with its own colors: assets/ui/vector draws them and assets/ui/iconos keeps the
-- pictures, by these names. They were uploaded under the group on 2026-12-25. While an id is empty,
-- Icon draws a tile with the first letter of the name.
local ICONS: { [string]: string } = {
	-- The buttons, the counters and the goals of the screen of the game.
	Shop = "rbxassetid://124208001058288",
	Index = "rbxassetid://136628635823598",
	More = "rbxassetid://107306557624147",
	Sprint = "rbxassetid://72245386602978",
	Calm = "rbxassetid://129357881427564",
	Coin = "rbxassetid://108181586105150",
	Speed = "rbxassetid://126571872325042",
	Rebirth = "rbxassetid://125914147823842",
	Upgrades = "rbxassetid://114744825363414",
	Paw = "rbxassetid://74296278740768",
	-- The nightcap of the first rebirth (spec 012, AL).
	Pajamas = "rbxassetid://91165191658868",
	Cart = "rbxassetid://108157269324624",
	Treadmill = "rbxassetid://99837899902617",
	EnergyDrink = "rbxassetid://93666598818370",
	Sleep = "rbxassetid://112213307889492",
	Lock = "rbxassetid://124917993679118",
	Legendary = "rbxassetid://82691499847273",
	-- The weight mark over a sleeping beast: it reaches home asleep, just in time or too heavy.
	Reach = "rbxassetid://100009019588506",
	Tight = "rbxassetid://111971600813102",
	Heavy = "rbxassetid://108601457857007",
	-- The biomes.
	Meadow = "rbxassetid://110382192354061",
	Swamp = "rbxassetid://84867055682528",
	Canyon = "rbxassetid://73078226341934",
	Frost = "rbxassetid://140677122552070",
	Volcano = "rbxassetid://140432595061711",
	-- The upgrades, the gifts and the settings.
	Feeder = "rbxassetid://99048060044951",
	SoftGrip = "rbxassetid://74515856077080",
	Gift = "rbxassetid://74564964498150",
	Check = "rbxassetid://107760226913403",
	Settings = "rbxassetid://118212077583823",
	Sound = "rbxassetid://93517876532581",
	Music = "rbxassetid://138782550098175",
	Sparkles = "rbxassetid://75126441954775",
	-- Drawn, and not uploaded yet: assets/ui/iconos/Vibration.png (spec 013).
	Vibration = "",
	-- One per row of Config/Shop, by its Icon.
	SpeedX2 = "rbxassetid://124070142978290",
	SpeedX4 = "rbxassetid://114352869888889",
	SpeedX8 = "rbxassetid://136599287472958",
	SpeedX16 = "rbxassetid://84588058720451",
	SpeedX32 = "rbxassetid://122143501585936",
	SpeedX64 = "rbxassetid://103503747864159",
	SpeedX128 = "rbxassetid://89338561593750",
	SpeedX256 = "rbxassetid://136109307844668",
	DoubleCoins = "rbxassetid://107738714043668",
	AutoCollect = "rbxassetid://83159126719175",
	Vip = "rbxassetid://72995335194135",
	CoinsSmall = "rbxassetid://85139919907098",
	CoinsMedium = "rbxassetid://108812621306566",
	CoinsLarge = "rbxassetid://72676202881479",
	CalmRefill = "rbxassetid://120512397481080",
	InstantRepair = "rbxassetid://93062693197607",
	SecondChance = "rbxassetid://73465146790909",
	-- No button shows it, so it has no picture.
	Capture = "",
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
	-- The same thud, for the steps of a mother that runs.
	GuardStep = "rbxassetid://3765689841",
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
