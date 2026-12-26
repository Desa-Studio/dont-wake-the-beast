--!strict
-- GoldenHour: what the game says about the hour of every week in which every night is special (spec 012, AS): on its
-- sign in the plaza and on the banner.

return table.freeze({
	Name = "Golden Hour",
	-- On the sign, over the time that is left.
	Starts = "Starts in",
	-- Until its last hour, when it begins for the player instead; the `%s` is "2 PM" (UI/HourWhen).
	When = table.freeze({ Saturday = "Saturday, %s", Sunday = "Sunday, %s" }),
	Ends = "Ends in",
	-- Under it, what it brings; the `%d` is how many times as many as ever.
	Brings = "%dx mutants",
	-- On the banner: as it begins, or to who comes in the middle of it, and once it is over.
	On = "GOLDEN HOUR! Way more mutated beasts!",
	Back = table.freeze({
		Saturday = "Golden Hour over! Back Saturday, %s!",
		Sunday = "Golden Hour over! Back Sunday, %s!",
	}),
	-- The same, if it ever began on another day.
	Over = "Golden Hour is over. Back next week!",
})
