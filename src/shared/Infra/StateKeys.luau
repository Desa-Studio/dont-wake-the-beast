--!strict
-- StateKeys: every key of a player's own state that the server replicates to that player's
-- client. PlayerStateSync refuses to write any other, and ClientState refuses to read it.

local StateKeys: { string } = {
	-- The beasts the player is carrying.
	"cargo",
	-- The beasts in the player's pen: a list of Types/Economy.PenEntry.
	"pen",
	-- The sleep bar of each beast the player carries: a list of Types/Trip.TripBeast.
	"trip",
	-- How many Calm charges the player has left.
	"calmCharges",
	-- The Calm in progress, a Types/Trip.CalmView; cleared while there is none.
	"calm",
	-- When the player may next calm the beast of another one for no charge, in server time; empty when they
	-- may already (spec 010).
	"freeHelp",
	-- Who calms the beast of the player, a Types/Trip.HelperView; cleared while nobody does (spec 009).
	"helper",
	-- The number of the player's plot, for the weight indicator.
	"plot",
	-- The player's balance of coins.
	"coins",
	-- How many beasts the player's pen holds.
	"penCapacity",
	-- The coins on the player's pen, a Types/Economy.Uncollected; `at` is server time.
	"uncollected",
	-- The level of each upgrade, a Types/Economy.UpgradeLevels.
	"upgrades",
	-- The beast waiting in the player's arms for room in a full pen, a Types/Economy.PenEntry;
	-- cleared while none waits.
	"fullPen",
	-- How long the player was away and what the pen made meanwhile, a Types/Economy.Absence sent once after
	-- the profile loads.
	"absence",
	-- The last beast that woke up in the Dream Bed since the player came, a Types/Economy.Woke (spec 010).
	"woke",
	-- The player's Speed as last credited (decision D71).
	"speed",
	-- The training in progress, a Types/Progress.Training; cleared while the player does not train.
	"training",
	-- When the player got on the treadmill, in server time, which their bubbles are counted from
	-- (Rules/BubbleRules); cleared while they do not train.
	"bubblesFrom",
	-- True for a player who trains and never popped a bubble: theirs say to tap them (spec 012, AZ).
	"bubbleTip",
	-- When the Energy Drink ends, in server time; cleared while there is none.
	"drinkUntil",
	-- How many rebirths the player did.
	"rebirths",
	-- How many carts the player has, as Rules/RebirthRules.cartsFor counts them (decision D74).
	"carts",
	-- The player's cart, a Types/Cart.CartView; cleared while the player has none (decision D77).
	"cart",
	-- The open biomes, Meadow included, in the order of Config/World.BiomeOrder (decision D78).
	"biomes",
	-- The Legendary alive, a Types/Biome.LegendaryView; cleared while there is none (decision D81).
	"legendary",
	-- The last step of the story of a Legendary, a Types/Biome.LegendaryStory; empty until somebody who
	-- plays with the player catches one (spec 007).
	"legendaryStory",
	-- What the player bought with Robux and what is for sale, a Types/Shop.ShopView.
	"shop",
	-- The escape window, a Types/Shop.EscapeView; cleared while none is open (decision D89).
	"escape",
	-- The step of the tutorial in course, a Types/Tutorial.TutorialView; cleared once it is done
	-- (decision D90).
	"tutorial",
	-- Where the golden beast of the tutorial still sleeps for who did its steps another day, as `x` and `z`; cleared
	-- once it does not wait for them (spec 013).
	"golden",
	-- Where the beast that a goal has near for the player sleeps, as `x` and `z`; cleared while it is not there (spec
	-- 013).
	"goalBeast",
	-- What the player delivered and the rewards collected, a Types/Collection.CollectionView
	-- (decision D95).
	"collection",
	-- The species and mutations whose reward waits, a Types/Collection.Obtained (spec 007).
	"collectionDue",
	-- The player's settings, a Types/Settings.Settings (decision D98).
	"settings",
	-- How many goals after the tutorial the player collected; empty until the tutorial is over (spec 006).
	"goals",
	-- What the player did of the goals past those, a Types/Goal.Tally; empty until then too (spec 009).
	"goalTally",
	-- How many friends who came with the player's invitation counted, up to Config/Invites.MaxFriends.
	"friends",
	-- The giant that wakes up and how calm it is, a Types/Giant.GiantView; cleared once it is over
	-- (spec 007, G1).
	"giant",
	-- The rare beasts that sleep somewhere, a list of Types/Wonder.WonderView, and the star about to fall on
	-- one, a Types/Wonder.StarView; cleared while there is none (spec 007, J4).
	"wonders",
	"star",
	-- How many seconds a trial moved the clock of the night ahead; empty in any other server (spec 007).
	"nightShift",
	-- True while there is a Golden Hour every week; empty with it switched off (spec 012, AS).
	"goldenHour",
	-- What the night peddler sells this player in the visit there is, a Types/Peddler.StockView; cleared while
	-- he is away (spec 009, K).
	"peddler",
	-- What the team turned off that the player would see, a Types/Switches.Off; empty with nothing off (spec 011, AD).
	"switchedOff",
}
table.freeze(StateKeys)

return StateKeys
