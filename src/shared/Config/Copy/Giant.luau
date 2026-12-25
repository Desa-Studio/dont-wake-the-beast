--!strict
-- Giant: what the game says about the giant that wakes up every half hour (spec 007, G1): on its bar, at
-- the top center of the HUD, and on the Calm button.

-- What each giant is called: short, so that the longest line fits on a phone.
local Names: { [string]: string } = {
	Tortoise = "Turtle",
	Bull = "Bull",
	Crocodile = "Croc",
	Dragon = "Dragon",
	PolarBear = "Bear",
	Salamander = "Lizard",
}
table.freeze(Names)

return table.freeze({
	Names = Names,
	Stirring = "The %s is stirring!",
	Calm = "Calm the %s!",
	-- For who has a beast in the arms, whose Calm is for the beast, or is in the tutorial.
	Awake = "The %s woke up!",
	-- Instead of any, to who would get there when it is over or when there is nothing left to help with.
	Late = "Too late for the %s this time!",
	-- Under those: the coins it pays, and how far it is; how many calm it, and that the player helped enough to be
	-- paid.
	Prize = "Calm it for +%s!",
	Far = "+%s · %d studs",
	Near = "Press Calm!",
	Soon = "Get ready to calm it!",
	Helping = "%d calming it",
	Ready = "%d on it, reward ready!",
	-- Its two endings.
	Asleep = "Good night, %s!",
	Paid = "+%s coins",
	Deep = "Beasts sleep tight!",
	Itch = "Ah... aah...",
	Sneeze = "ACHOO!",
	Harmless = "Hee hee! No harm done!",
	-- On the Calm button.
	Button = "Calm it!",
	Holding = "Shhh...",
})
