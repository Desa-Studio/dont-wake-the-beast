--!strict
-- Dreams: what the game says of the Dream Bed (spec 010, P): on the card of each beast of the pen, over the bed and
-- when one wakes up. A `%s` is where how long is left or the name of a beast goes.

return table.freeze({
	-- The button that puts a beast in it, with the word of the goal that asks for it (Copy/Goals.List.nap), and while
	-- the server answers.
	Grow = "To bed!",
	Going = "Shhh…",
	-- On that button, half as wide as its card, and over the bed of the player while nobody new may sleep in it
	-- (Config/Switches).
	Closed = "Closed",
	SignClosed = "Bed closed",
	-- On the card of the one that sleeps, over how long is left; and the same in one line, over the bed.
	Bigger = "Bigger in",
	Sign = "Wakes up bigger in %s",
	SignBig = "Wakes up BIG in %s",
	-- Over the bed of the player while it is empty; and over one whose beast is up and waits to be seen, and while
	-- it grows.
	Empty = "Grow BIG beasts here!",
	Up = "Good morning!",
	Grew = "It grew!",
	GrewBig = "It's BIG!",
	-- The button that takes it out before its time, its second press, and while the server answers.
	Wake = "Wake up",
	Sure = "Sure? No growth!",
	Waking = "Waking…",
	-- When it wakes up by itself: a small one, and one that is big now. Then what it made and what it makes.
	Woke = "%s grew! %s → %s",
	WokeBig = "%s is BIG! %s → %s",
})
