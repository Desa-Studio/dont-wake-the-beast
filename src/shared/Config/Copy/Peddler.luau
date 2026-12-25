--!strict
-- Peddler: what the game says of the night peddler and of what he sells (spec 009, K).

return table.freeze({
	Name = "Snoozy Sam",
	-- On the banner, as he comes out of the woods.
	Here = "Snoozy Sam is here! See what he sells!",
	-- On his post in the plaza, over the time left; and where `%s` is that time, on his window.
	Back = "Back in",
	Stays = "Leaves in",
	Leaves = "Leaves in %s",
	Coming = "On his way!",
	Leaving = "Good night!",
	-- The goods that are no beast: what each one is and does. The `%s` is how much Speed.
	Drink = "Energy Drink",
	DrinkEffect = "2x training, 5 min",
	Speed = "+%s Speed",
	SpeedEffect = "Right now!",
	Chance = "Second Chance",
	ChanceEffect = "Saves a beast once",
	-- On the button of what the player took, and of a beast without room.
	Sold = "Got it!",
	Buying = "Zzz…",
	PenFull = "Pen is full!",
})
