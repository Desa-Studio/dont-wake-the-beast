--!strict
-- GoldenHour: what the game says about the hour of every week in which every night is special (spec 012, AS): on its
-- sign in the plaza and on the banner.

return table.freeze({
	Name = "Golden Hour",
	-- On the sign, over the time that is left.
	Starts = "Starts in",
	Ends = "Ends in",
	-- Under it, what it brings; the `%d` is how many times as many as ever.
	Brings = "%dx mutants",
	-- On the banner: as it begins, or to who comes in the middle of it, and once it is over.
	On = "GOLDEN HOUR! Way more mutated beasts!",
	Over = "Golden Hour is over. Back next week!",
})
