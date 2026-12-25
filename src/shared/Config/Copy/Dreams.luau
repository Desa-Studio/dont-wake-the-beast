--!strict
-- Dreams: what the game says of the Dream Bed (spec 010, P): on the card of each beast of the pen, over the bed and
-- when one wakes up. A `%s` is where how long is left or the name of a beast goes.

return table.freeze({
	-- On the sign of the bed.
	Name = "Dream Bed",
	-- The button that puts a beast in it, and while the server answers.
	Grow = "Grow!",
	Going = "Shhh…",
	-- On the card of the one that sleeps, over how long is left; and the same in one line, over the bed.
	Bigger = "Bigger in",
	Sign = "Wakes up bigger in %s",
	-- The button that takes it out before its time, its second press, and while the server answers.
	Wake = "Wake up",
	Sure = "Sure? No growth!",
	Waking = "Waking…",
	-- When it wakes up by itself: a small one, and one that is big now.
	Woke = "Your %s woke up bigger!",
	WokeBig = "Your %s woke up BIG!",
})
