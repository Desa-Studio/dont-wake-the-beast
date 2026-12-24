--!strict
-- Goals: what the HUD says once the tutorial is over (spec 006): each goal of Config/Goals by its Id, the
-- button that pays it and the bar of the next rebirth.

local frozen = table.freeze

local LIST: { [string]: string } = {
	beasts4 = "Bring home 4 beasts",
	speed300 = "Reach 300 Speed",
	upgrades3 = "Buy 3 upgrades",
	speed1000 = "Reach 1,000 Speed",
	epic = "Bring home an Epic",
	beasts8 = "Bring home 8 beasts",
	rebirth1 = "Rebirth: new treadmill!",
	swamp = "Unlock Swamp",
	speed800 = "Reach 800 Speed",
	swampBeast = "Haul a Swamp beast home",
	rebirth2 = "Rebirth again: a cart!",
	cart = "Upgrade your cart",
	canyon = "Unlock Canyon",
}
frozen(LIST)

return frozen({
	List = LIST,
	-- The `%s` is how many coins.
	Claim = "Claim %s!",
	Waiting = "Waiting…",
	CanRebirth = "Ready to rebirth!",
	-- Of what a goal asks: what the player has and how much it is.
	Progress = "%s/%s",
	-- The bar under the Speed: how much of the next rebirth the player has.
	Rebirth = "Rebirth %d%%",
	RebirthReady = "Ready!",
})
