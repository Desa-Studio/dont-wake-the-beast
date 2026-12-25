--!strict
-- Bed: what the bed of dreams of a pen says over itself (spec 010, P).

return table.freeze({
	-- Over the player's own bed while nobody sleeps in it.
	Empty = "Tuck a beast in!",
	-- The `%s` is how long is left, as "7h 32m": for one that wakes up BIG and for one that only grows.
	Big = "Wakes up BIG in %s",
	Bigger = "Wakes up bigger in %s",
	-- It is up, and waits for its owner.
	Awake = "Good morning!",
	-- While it grows.
	GrewBig = "It's BIG!",
	Grew = "It grew!",
})
