--!strict
-- Home: what the game says of what the player wins at home (J3 of spec 007): what training is for, what a
-- beast brings, what a rebirth gives and what the pen makes without them. A `%s` is where an amount goes.

local frozen = table.freeze

return frozen({
	-- Over the Stop button. The name of the beast goes over the bar, and the word of its mark after it.
	Training = frozen({
		Left = "%s to go",
		Rebirth = "Next rebirth",
		GetIt = "Go get it!",
		-- In place of what a bubble gives, for who never popped one.
		Tap = "Tap!",
	}),
	-- What a delivery adds to the pen: "+3/s". And one with a mutation, before the name of its species.
	Party = frozen({
		Gain = "+%s",
		Mutated = "%s %s",
		-- What a new species pays as it comes, in the tutorial: alone, and after what it makes each second.
		Found = "New! +%s coins",
		Both = "%s and +%s coins",
	}),
	-- What a catch says of a species the player never brought home, instead of its name and what it makes: that is
	-- found out at home.
	Catch = frozen({ New = "New!" }),
	-- What a rebirth gives, one card each; `Training` and `Was` take an amount per second.
	Reborn = frozen({
		Title = "REBIRTH %d!",
		Training = "Training %s",
		Was = "was %s",
		Stay = "Your beasts stay!",
		Cart = "New cart!",
		-- The last shot of the first one.
		Pajamas = "STARRY PAJAMAS!",
		Earned = "Yours for your first rebirth!",
	}),
	-- Under the name of the own pen: the most it makes while the player is not there.
	Away = "Makes %s while you're away!",
	-- On the card of a species or a mutation the player had never delivered.
	Find = frozen({ Coins = "+%s" }),
})
