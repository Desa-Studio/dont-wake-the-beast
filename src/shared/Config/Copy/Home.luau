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
	}),
	-- What a delivery adds to the pen: "+3/s". And one with a mutation, before the name of its species.
	Party = frozen({
		Gain = "+%s",
		Mutated = "%s %s",
	}),
})
