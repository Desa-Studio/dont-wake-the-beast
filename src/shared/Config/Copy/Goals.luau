--!strict
-- Goals: what the HUD says once the tutorial is over (specs 006 and 009): each goal of Config/Goals by its Id, the
-- button that pays it and the bar of the next rebirth.

local frozen = table.freeze

local LIST: { [string]: string } = {
	beasts5 = "Bring home 5 beasts",
	speed300 = "Reach 300 Speed",
	upgrades3 = "Buy 3 upgrades",
	speed1000 = "Reach 1,000 Speed",
	epic = "Bring home an Epic",
	rare1 = "Bring home a Rare",
	epic1 = "Bring home an Epic",
	epic2 = "Get one more Epic!",
	epic3 = "Get one more Epic!",
	epic4 = "Get the golden Epic!",
	epic5 = "Get the BIG one!",
	epic6 = "Catch the Swamp beast!",
	epic7 = "Get the Crystal one!",
	epic8 = "Get one more Epic!",
	epic9 = "Get the tiny one!",
	epic10 = "One more from Swamp!",
	epic11 = "Get the BIG golden one!",
	epic12 = "Take it from its mom!",
	stretch400 = "Reach 400 Speed",
	stretch500 = "Reach 500 Speed",
	stretch600 = "Reach 600 Speed",
	stretch700 = "Reach 700 Speed",
	stretch850 = "Reach 850 Speed",
	stretch1200 = "Reach 1,200 Speed",
	stretch1400 = "Reach 1,375 Speed",
	stretch1600 = "Reach 1,550 Speed",
	stretch1800 = "Reach 1,700 Speed",
	stretch2000 = "Reach 2,000 Speed",
	beasts8 = "Bring home 8 beasts",
	rebirth1 = "Rebirth: new treadmill!",
	swamp = "Unlock Swamp",
	speed800 = "Reach 800 Speed",
	swampBeast = "Haul a Swamp beast home",
	rebirth2 = "Rebirth again: a cart!",
	cart = "Upgrade your cart",
	canyon = "Unlock Canyon",
	legendary = "Bring home a Legendary",
	giant = "Calm the Giant",
	canyonBeast = "Haul a Canyon one home",
	mutant = "Get a Golden or better",
	fullPen = "Fill up your pen",
	species8 = "Find 8 kinds of beasts",
	species12 = "Find 12 kinds of beasts",
	species16 = "Find 16 kinds of beasts",
	species20 = "Find 20 kinds of beasts",
	frost = "Unlock Frost",
	frostBeast = "Haul a Frost one home",
	volcano = "Unlock Volcano",
	volcanoBeast = "Haul a Volcano one home",
	-- An even rebirth gives a cart (Config/Rebirth), and every one a faster treadmill.
	rebirth3 = "Rebirth 3: more Speed!",
	rebirth4 = "Rebirth 4: a new cart!",
	rebirth5 = "Rebirth 5: more Speed!",
	rebirth6 = "Rebirth 6: a new cart!",
	rebirth7 = "Rebirth 7: more Speed!",
	rebirth8 = "Rebirth 8: a new cart!",
	rebirth9 = "Rebirth 9: more Speed!",
	rebirth10 = "Rebirth 10: a new cart!",
	home5 = "Bring home 5 beasts",
	rares3 = "Bring home 3 Rares",
	train = "Train for 1 minute",
	upgrade = "Buy an upgrade",
	swamp3 = "Bring 3 from Swamp",
	epics2 = "Bring home 2 Epics",
	drink = "Try an Energy Drink",
	help = "Calm a friend's beast",
	nap = "Tuck a beast in bed!",
}
frozen(LIST)
-- What the errands that visit a giant say, by its name in Config/Giant: whole, since in other languages the
-- article goes with each of them.
local VISIT: { [string]: string } = {
	Bull = "Visit the Bull!",
	Crocodile = "Visit the Croc!",
	Dragon = "Visit the Dragon!",
	PolarBear = "Visit the Bear!",
	Salamander = "Visit the Lizard!",
}
frozen(VISIT)

return frozen({
	List = LIST,
	Visit = VISIT,
	-- Under the goal that is met. The `%s` is how many coins.
	Claim = "Claim %s!",
	Waiting = "Waiting…",
	CanRebirth = "Ready to rebirth!",
	-- What the pen made while the player was away and waits on its plate. The `%s` is how many coins.
	Collect = "Collect %s!",
	-- What who found no bed for their beast is sent for.
	Another = "Go get one more beast!",
	-- What a press on the goal of helping says, whose mark is Copy.Trip.Help.Mark, and on that of the drink.
	HelpHow = "Look for the blue Help! sign",
	DrinkHow = "Get on your treadmill to buy it!",
	-- Of what a goal asks: what the player has and how much it is.
	Progress = "%s/%s",
	-- On the tile of a phone: a share of what there is to count, or its name.
	Share = "%d%%",
	Tile = "Goal",
	-- The bar under the Speed: how much of the next rebirth the player has.
	Rebirth = "Rebirth %d%%",
	RebirthReady = "Ready!",
})
