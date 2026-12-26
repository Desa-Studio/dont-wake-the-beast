--!strict
-- Trip: the sentence that ends a trip (spec 007, J2): why a beast woke up, what comforts its player, what
-- to watch on the ground, a close call and a Calm at the last moment.
local TripTypes = require(script.Parent.Parent.Parent.Types.Trip)

local frozen = table.freeze

-- Under `Lost`, by what woke the beast up. The `%d` is how many times it hit.
local WHY: { [TripTypes.LossCause]: { read one: string, read many: string } } = {
	holes = frozen({ one = "1 hole on the way", many = "%d holes on the way" }),
	rocks = frozen({ one = "1 rock on the way", many = "%d rocks on the way" }),
	jumps = frozen({ one = "Carry it, don't jump!", many = "Carry it, don't jump!" }),
	rams = frozen({ one = "A wild beast hit you", many = "Wild beasts hit you x%d" }),
	speed = frozen({ one = "Too slow! Train more!", many = "Too slow! Train more!" }),
}
frozen(WHY)
-- The first time ever a player gets into each with a beast: what it is and what it does (spec 011, AH). Of the
-- noise they make, the first time a beast hears it: what to do (spec 014, DM).
local WATCH: { [TripTypes.Tip]: { read Title: string, read Detail: string } } = {
	pothole = frozen({ Title = "Watch the holes!", Detail = "They wake your beast!" }),
	rock = frozen({ Title = "Watch the rocks!", Detail = "They wake your beast!" }),
	mud = frozen({ Title = "Watch the mud!", Detail = "It slows you down!" }),
	noise = frozen({ Title = "Running is loud!", Detail = "Walk near sleeping beasts!" }),
}
frozen(WATCH)

return frozen({
	Lost = "It woke up!",
	Why = WHY,
	Watch = WATCH,
	Comfort = frozen({ Title = "+%s Speed!", Detail = "So close!" }),
	-- `Last` is for less than a second.
	Close = frozen({
		Title = "Phew!",
		Many = "%d seconds left! +%s",
		One = "1 second left! +%s",
		Last = "Just in time! +%s",
	}),
	Saved = "Saved it!",
	-- The mother of what the player took runs after them (spec 009, L).
	Guard = frozen({
		-- The first one a player meets says what to do.
		First = frozen({ Title = "Mom woke up!", Detail = "Sprint to get away!" }),
		Woke = frozen({ Title = "Mom woke up!", Detail = "Stay ahead of her!" }),
		Outran = frozen({ Title = "You got away!", Detail = "Mom is asleep again!" }),
		Paid = "Mom is asleep again! +%s",
	}),
	-- Two players and one beast (spec 009, B). `Mark` is over whoever needs a Calm of another; `Stay` and `By`
	-- are for them while they get it. `%s` is the name of the other one and then the coins.
	Help = frozen({
		Mark = "Help!",
		Stay = "Stand still!",
		By = "%s is helping!",
		Thanks = "Thanks!",
		Helped = "%s helped you!",
		Gave = "You helped %s!",
		Paid = "You helped %s! +%s",
		-- For everybody else (spec 010, Q): who saved it, whose it is and what it is called.
		News = "%s saved %s's %s!",
	}),
})
