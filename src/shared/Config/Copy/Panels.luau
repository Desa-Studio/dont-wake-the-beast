--!strict
-- Panels: the texts of the panels: the names of those the player opens from the HUD or from More, and
-- what those of the pen and the shop say. A `%s` or a `%d` is where a number or a name goes. Those of
-- the collection and the settings have files of their own.

-- What an upgrade gives: `Text` under the amount, and how the amount is written.
export type Effect = { read Text: string, read Value: string }

local Effects: { [string]: Effect } = {
	Pen = { Text = "Pen spaces", Value = "%d" },
	Feeder = { Text = "More coins", Value = "+%d%%" },
	CalmKit = { Text = "Calm charges", Value = "%d" },
	SoftGrip = { Text = "Sleep drains slower", Value = "%d%%" },
	Cage = { Text = "Cage health", Value = "+%d" },
	Suspension = { Text = "Softer bumps", Value = "%d%%" },
}
for _, effect in Effects do
	table.freeze(effect)
end
table.freeze(Effects)

-- The name of each group of the shop, by its key.
local ShopGroups: { [string]: string } =
	{ Speed = "Speed", Passes = "Passes", Coins = "Coins", Helpers = "Helpers" }
table.freeze(ShopGroups)

-- What the player reads when they get something they paid for, by its key, where "is yours!" would be
-- odd: it is used at once.
local Used: { [string]: string } = {
	CalmRefill = "Your Calm is full!",
	InstantRepair = "Your cart is good as new!",
}
table.freeze(Used)

return table.freeze({
	Biomes = "Biomes",
	Index = "Index",
	More = "Menu",
	Settings = "Settings",
	-- Before the server sends what a panel shows, and when it takes long.
	Loading = "Loading…",
	Slow = "Still loading. Hang tight!",
	-- The button of what the player cannot pay, and what it answers.
	Missing = "Need %s",
	Pen = table.freeze({
		Title = "My Pen",
		-- An empty pen, and the button that takes the player back to the game.
		Empty = "Go catch a beast!",
		Go = "Let's go!",
		Sell = "Sell %s",
		Sure = "Sure? %s",
		Selling = "Selling…",
		-- The places the next level of the Pen upgrade opens, and the button that goes there.
		Locked = "Pen upgrade Lv %d",
		LockedSpaces = "+%d spaces",
		Upgrade = "Upgrade",
	}),
	FullPen = table.freeze({
		Title = "Your pen is full!",
		Message = "Sell one to make room. The new beast can go too.",
		-- The same for who has the coins for more room.
		Grow = "Make more room, or sell one!",
		New = "NEW",
	}),
	Biome = table.freeze({
		Unlock = "Unlock",
		Unlocking = "Unlocking…",
		Open = "Open",
		Price = "%s coins",
		-- One that waits for the biome before it, and what its button answers.
		Needs = "Needs %s",
		First = "Unlock %s first!",
	}),
	Upgrades = table.freeze({
		Title = "Upgrades",
		Max = "MAX",
		NeedsCart = "Needs a cart",
		CartFrom = "You get a cart at rebirth %d!",
		-- An amount now and with the next level.
		Change = "%s → %s",
		Effects = Effects,
	}),
	Shop = table.freeze({
		Title = "Shop",
		Groups = ShopGroups,
		-- The button of a row: nothing to buy yet, what waits, what the player has and what is sold.
		Soon = "Coming soon",
		Opening = "Opening…",
		Confirming = "Confirming…",
		Active = "Active",
		Test = "TEST",
		Buy = "Buy",
		NeedsCart = "Needs a cart",
		-- What the next step of the Speed ladder does, and what the row says after the last one.
		Step = "Train x%d → x%d, forever",
		TopStep = "Top speed, forever!",
		Max = "MAX",
		-- Under what a row does.
		ConfirmingNote = "Roblox is checking. Hang on!",
		-- The prompt of Roblox always shows the price.
		LateNote = "Tap Buy to see the price!",
		-- A step paid before the one it needs, which is the one on sale.
		StepPaid = "x%d is paid! Get this first.",
		-- At the right of the name of a group.
		TrainsAt = "You train at x%d",
		SoonNote = "Opening soon!",
		CoinsNote = "Coins reset when you rebirth.",
		SavedNote = "Second Chance saved: %d",
		Pack = "+%s coins",
		-- What the pen makes a second, now and with 2x Coins.
		Doubled = "Your pen: %s → %s",
		-- What the player got. `Unknown` is what this client has no name for.
		Unknown = "Your purchase",
		Got = "%s is yours!",
		Used = Used,
		PassOn = "%s is on!",
		Paid = "+%s coins!",
		Unused = "Nothing to use it on, so you got %s coins!",
		Saved = "Second Chance saved for your next escape!",
		Rescued = "Saved! Your beast is asleep again.",
		-- The same with the Second Chance a player starts with.
		First = "Saved! First one's free.",
		Waiting = "%s is waiting! Get the step before it.",
	}),
	Rebirth = table.freeze({
		Title = "Rebirth",
		Button = "Rebirth",
		Confirm = "Confirm",
		Waiting = "Rebirthing…",
		Max = "MAX",
		MaxTitle = "Max rebirths reached!",
		MaxNote = "You did all %d. Wow!",
		Warning = "Sure? All your coins will be gone, bought ones too.",
		-- Beside the warning, what those coins nearly open or can open now: how many are missing and the biome.
		NearBiome = "%s more opens %s!",
		HasBiome = "You can open %s first!",
		Speed = "Speed %s / %s",
		Coins = "Coins %s / %s",
		-- What the player gets: its level, how much faster the Speed grows and the cart of some.
		Level = "Lv %d",
		Faster = "x%s faster",
		Cart = "+ Cart",
		Pajamas = "+ Pajamas",
		-- What stands in the way, beside what the bars say.
		Carrying = "Drop off your beast first",
		Training = "Step off the treadmill first",
		Lose = "Lose",
		LoseItems = table.freeze({
			Speed = "Speed",
			Coins = "Coins",
			Upgrades = "Upgrades",
		}),
		Keep = "Keep",
		KeepItems = "Pen, beasts, carts, biomes, passes",
	}),
})
