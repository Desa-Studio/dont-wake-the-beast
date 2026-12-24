--!strict
-- Hud: the texts of the HUD, the notices, the tutorial and the marks over the world. A `%s` or a `%d` is
-- where a name, an amount, a price or some seconds go. A button says it whole and, folded to a tile on a
-- phone, in a word.

local frozen = table.freeze

-- What the tutorial says for each goal of Types/Tutorial. The `%s` is how the player asks for the
-- action: its key or, on touch, the name of its button.
local TUTORIAL: { [string]: string } = {
	capture = "Hold %s next to the sleeping beast!",
	deliver = "Carry it home before it wakes up!",
	collect = "Step on the plate to grab your coins!",
	train = "Hop on your treadmill to get faster!",
	rare = "You're faster now! Go get a Snorehorn!",
	bring = "Bar low? Stop and press %s!",
	upgrade = "Step on the Upgrades circle!",
}
frozen(TUTORIAL)
-- By the indicator of HaulRules.
local MARKS: { [string]: string } = { reach = "Easy", tight = "Risky", heavy = "Too heavy" }
frozen(MARKS)

return frozen({
	-- The buttons that open the panels; the names of the others are in Copy.Panels.
	Panels = frozen({ Pen = "Pen", Upgrades = "Upgrades", Rebirth = "Rebirth", Shop = "Shop" }),
	-- The buttons of a trip.
	Capture = "Capture",
	Locked = "Locked",
	Calm = "Calm x%d",
	Help = "Help x%d",
	Sprint = "Sprint",
	Drink = "Energy Drink",
	-- The Sleep bar of a beast. One that is awake waits for a Calm in the cart once it is home.
	Sleep = frozen({ Asleep = "Sleep %d%%", Awake = "Awake!", AtHome = "Use Calm!" }),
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
		Left = "Save your beast! %d",
		Button = "Second Chance",
		Test = "Second Chance TEST",
		Priced = "Second Chance %s %s",
		Waiting = "Waiting…",
		Close = "X",
	}),
	Legendary = "A Legendary %s appeared in %s!",
	WelcomeBack = "Welcome back! Your pen made %s coins!",
	Tutorial = TUTORIAL,
	-- Instead of those: on the treadmill, before and after the Speed the step asks for; and with no Calm left.
	Training = "Keep running! %s Speed to go!",
	Trained = "Fast enough! Press Stop to hop off!",
	Refill = "Out of Calm! Go home to refill it.",
	Goodbye = "You're ready! Fill that pen!",
	-- The mark over a sleeping beast.
	Marks = MARKS,
	-- The labels over the player's own plot.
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
	Plot = frozen({ Delivery = "Drop here!", Plate = "Your coins", Pen = "Your pen" }),
})
