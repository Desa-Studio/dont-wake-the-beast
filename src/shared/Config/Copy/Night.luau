--!strict
-- Night: what the game says about the night of every five minutes and what some of them bring (spec 007,
-- J1): on the clock of the HUD and on the banner.

return table.freeze({
	-- On the clock, under the time left: what comes, in the last minute, and what the night is good for. No bar
	-- falls then, and a bump leaves enough for no beast to wake up.
	Night = "Night",
	Asleep = "Safe to carry!",
	-- While a Golden Moon counts, over the time that its golden beasts stay.
	Moon = "Golden Moon",
	-- On the banner, as the night falls. The `%d` is how many seconds it lasts.
	Fell = "Deep Sleep! Beasts won't wake up for %ds!",
	Golden = "GOLDEN MOON! Beasts turn golden!",
	Long = "LONG NAP! %ds of deep sleep!",
	Dawned = "Good morning! New beasts are out!",
	-- The same after a Golden Moon, whose beasts stay golden until the next night.
	GoldenDawned = "Good morning! Golden beasts are out!",
	-- A beast of the next biome that sleeps in the farthest one the player has open: its own biome first.
	Stray = "A %s beast wandered into %s!",
	-- The story of a Legendary: a `%s` is a player, the beast or the biome where it got away.
	Caught = "%s caught the %s!",
	Escaped = "It got away in %s! Catch it!",
	EscapedHome = "It got away by the plaza! Catch it!",
	Home = "%s got it home!",
})
