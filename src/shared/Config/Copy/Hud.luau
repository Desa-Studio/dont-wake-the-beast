--!strict
-- Hud: the texts of the HUD, the notices, the tutorial and the marks over the world. A `%s` or a `%d` is
-- where a name, an amount, a price or some seconds go. A button says it whole and, folded to a tile on a
-- phone, in a word.

local frozen = table.freeze

-- What the tutorial says for each goal of Types/Tutorial, in six words at most. The `%s` is how the player asks for the
-- action: its key or, on touch, the name of its button.
local TUTORIAL: { [string]: string } = {
	capture = "Hold %s by the beast!",
	deliver = "Carry it home before it wakes!",
	collect = "Step on the gold plate!",
	train = "Hop on your treadmill!",
	uncommon = "Now catch a Dandy Dozer!",
	rare = "Now catch a Snorehorn!",
	bring = "Bar low? Stop, press %s!",
	upgrade = "Step on the Upgrades circle!",
	golden = "Lucky! Go get the golden one!",
}
frozen(TUTORIAL)
-- By the indicator of HaulRules.
local MARKS: { [string]: string } =
	{ reach = "Easy", tight = "Risky", heavy = "Too heavy", heard = "It heard you!" }
frozen(MARKS)

return frozen({
	-- The buttons that open the panels; the names of the others are in Copy.Panels.
	Panels = frozen({ Pen = "Pen", Upgrades = "Upgrades", Rebirth = "Rebirth", Shop = "Shop" }),
	-- The buttons of a trip.
	Capture = "Capture",
	Locked = "Locked",
	Calm = "Calm x%d",
	Help = "Help x%d",
	-- The one that takes no charge, and how long until the next one for who has none left; and the first on the
	-- tile of a phone, where the other is a clock.
	HelpFree = "Help FREE",
	HelpIn = "Help in %ds",
	HelpFreeShort = "FREE!",
	Sprint = "Sprint",
	Drink = "Energy Drink",
	-- On a phone, over the picture of the can and the price.
	DrinkShort = "Energy",
	-- For who presses it without the coins.
	DrinkPoor = "Need %s more coins!",
	-- The Sleep bar of a beast. One that is awake waits for a Calm in the cart once it is home.
	-- On a phone, `Rest` and `More` are for the ones that do not show, asleep or not: how many and the lowest.
	Sleep = frozen({
		Asleep = "Sleep %d%%",
		-- Instead of it, for the one that wakes up first, with little time left.
		Wakes = "Wakes in %ds",
		Awake = "Awake!",
		AtHome = "Press Calm!",
		Rest = "%d asleep %d%%",
		More = "%d more %d%%",
		-- What a bump took.
		Lost = "-%d",
	}),
	-- The cart: its buttons, its bar and what it says when it breaks and the first time there is one.
	Cart = frozen({
		Take = frozen({ Button = "Take cart", Tile = "Take" }),
		Park = frozen({ Button = "Park cart", Tile = "Park" }),
		Repair = "Fix now (%s)",
		Cage = "Cage %s/%s",
		Back = "Free fix in %ds",
		Home = "Go home to fix it",
		Broke = "Your cart broke!",
		New = "You got a cart! It holds more beasts.",
	}),
	-- The barrier of a biome: what opens it, how many coins are missing and which biome goes before.
	Barrier = frozen({
		Ready = "Unlock %s: %s",
		Poor = "%s: %s to go",
		Previous = "Unlock %s first",
		Tile = "Locked",
	}),
	BiomeOpen = "%s is open! Walk right in!",
	-- The offer to save the beast that woke up.
	Chance = frozen({
		Title = "Save your beast!",
		Button = "Second Chance",
		Test = "Second Chance TEST",
		Priced = "Second Chance %s %s",
		Waiting = "Waiting…",
		Close = "X",
	}),
	Legendary = "A Legendary %s appeared in %s!",
	-- Under its name, in the film of one.
	Scene = "Legendary in %s!",
	WelcomeBack = "Welcome back! Your pen made %s coins!",
	-- The same once the pen made all it makes alone.
	WelcomeBackMost = "Welcome back! Your pen made %s coins! (max)",
	Tutorial = TUTORIAL,
	-- Instead of those: on the treadmill, before and after the Speed the step asks for; and with no Calm left.
	Training = "%s Speed to go!",
	Trained = "Fast enough! Press Stop!",
	Refill = "Out of Calm! Go home!",
	-- Instead of `capture`, while the beast is still far.
	Follow = "Follow the arrows to a beast!",
	-- Instead of it on touch, once its button shows.
	CaptureTouch = "Hold the Capture button!",
	Find = "Find a sleeping beast!",
	Goodbye = "You're ready! Fill that pen!",
	-- When another player takes the beast that the arrows led to, and when it is just not there any more.
	Taken = "Somebody else got it!",
	Gone = "It's gone! Find another one!",
	-- What helps a beast about to wake up: a Calm or, without any left, running home. One press is
	-- enough, and another one does not stop it.
	Danger = frozen({
		Calm = "Stop! Press Calm!",
		Run = "Run home!",
		-- The same to who has no Calm left.
		RunOut = "Out of Calm! Run home!",
		-- The same while the beasts awake in a cart are about to break it.
		CageCalm = "Cage breaking! Press Calm!",
		CageRun = "Cage breaking! Run home!",
	}),
	-- The mark over a sleeping beast.
	Marks = MARKS,
	-- The signs of the stands of the plot: a level, the room of the pen or a biome, now and next.
	Stands = frozen({
		Treadmill = "Treadmill",
		Level = "Lv %d → %d",
		Beasts = "%d/%d beasts",
		Spaces = "%d → %d spaces",
		Next = "Next biome",
		AllOpen = "All open!",
		Max = "MAX",
	}),
	-- The labels over the player's own plot.
	Plot = frozen({
		Delivery = "Drop here!",
		Plate = "Your coins",
		Pen = "Your pen",
		-- Where a broken cart parks, whose fix is free for who waits.
		Cart = "Fix it sooner",
	}),
})
