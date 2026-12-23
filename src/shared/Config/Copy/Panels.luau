--!strict
-- Panels: the texts of the panels: the names of those the player opens from the HUD or from More, and
-- what those of the pen say. A `%s` or a `%d` is where a number goes. The rest come with R001-T122.

-- What an upgrade gives: `Text` around the amount, and how the amount is written.
export type Effect = { read Text: string, read Value: string }

local Effects: { [string]: Effect } = {
	Pen = { Text = "%s pen spaces", Value = "%d" },
	Feeder = { Text = "%s coins", Value = "+%d%%" },
	CalmKit = { Text = "%s Calm charges", Value = "%d" },
	SoftGrip = { Text = "Sleep drains %s slower", Value = "%d%%" },
	Cage = { Text = "%s cage health", Value = "+%d" },
	Suspension = { Text = "Bumps hurt %s less", Value = "%d%%" },
}
for _, effect in Effects do
	table.freeze(effect)
end
table.freeze(Effects)

return table.freeze({
	Biomes = "Biomes",
	Index = "Index",
	More = "More",
	Settings = "Settings",
	-- Before the server sends what a panel shows, and when it takes long.
	Loading = "Loading…",
	Slow = "Still loading. Hang tight!",
	-- Under a price the player cannot pay, and what its button answers.
	Missing = "Need %s more",
	MissingCoins = "Need %s more coins!",
	Pen = table.freeze({
		Title = "My Pen",
		Space = "Pen space",
		Hint = "Pick a beast to sell it.",
		-- An empty pen, and the button that takes the player back to the game.
		Empty = "Go catch a beast!",
		Go = "Let's go!",
		Sell = "Sell %s",
		Sure = "Sure? %s",
		Selling = "Selling…",
		-- The place the next level of the Pen upgrade opens.
		Locked = "Upgrade Pen to Lv %d",
		LockedSpaces = "+%d spaces",
	}),
	FullPen = table.freeze({
		Title = "Your pen is full!",
		Message = "Sell one to make room. The new beast can go too.",
		New = "New",
	}),
	Upgrades = table.freeze({
		Title = "Upgrades",
		Level = "Lv %d/%d",
		Max = "MAX",
		NeedsCart = "Needs a cart",
		CartFrom = "Cart at rebirth %d",
		-- An amount now and with the next level.
		Change = "%s → %s",
		Effects = Effects,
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
		Speed = "Speed %s / %s",
		Coins = "Coins %s / %s",
		-- What the player gets.
		Treadmill = "+ Treadmill Lv %d",
		Cart = "+ Cart",
		-- What stands in the way, or nothing.
		Ready = "Ready to go!",
		NeedSpeed = "Need %s more Speed",
		NeedCoins = "Need %s more coins",
		NeedBoth = "Need %s Speed and %s coins",
		Carrying = "Drop off your beast first",
		Training = "Step off the treadmill first",
		Lose = "You lose",
		LoseItems = table.freeze({
			"Speed",
			"Coins, bought ones too",
			"Coins on your pen",
			"Upgrades (not Pen)",
		}),
		Keep = "You keep",
		KeepItems = table.freeze({ "Beasts", "Pen space", "Carts", "Biomes", "Passes" }),
	}),
})
