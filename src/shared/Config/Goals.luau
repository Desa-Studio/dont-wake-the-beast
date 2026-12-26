--!strict
-- Goals: what the player is asked to do next and what each one pays. First List, in order, from the end of
-- the tutorial to Canyon (spec 006); then Big, each paid when it happens but those that go between two of the list
-- (spec 013), and beside them the Errands, small ones that come round for ever (spec 009). docs/balance.md says why they go like this.
local Beast = require(script.Parent.Parent.Types.Beast)
local Goal = require(script.Parent.Parent.Types.Goal)

export type GoalsConfig = {
	read List: { Goal.Goal },
	-- In the order they are asked for, once List is done or, for one with `From`, that many of its goals are.
	read Big: { Goal.Goal },
	-- One at a time, in turns, from the moment `ErrandsFrom` goals of List are done.
	read Errands: { Goal.Goal },
	read ErrandsFrom: number,
	-- How many beasts are laid near, at most, for a goal of List that has one.
	read NearMost: number,
	-- A goal pays what the pen makes in so many seconds, and no less than `RewardMin` coins.
	read RewardSeconds: number,
	read RewardMin: number,
	-- The same for an errand, which comes round.
	read ErrandSeconds: number,
	-- The giants of Config/Giant to go and see, and from how near.
	read Visits: { string },
	read VisitStuds: number,
	-- An upgrade is asked for only when one costs this share, or less, of what the player saves for.
	read SpareShare: number,
	-- The marks in Tally.big of a beast of another player that was calmed, of one that went to the Dream Bed and
	-- of an Energy Drink, which ends in the coins it cost: "drankFor2000". No Id of a goal starts like them.
	read Deeds: {
		read Drank: string,
		read Helped: string,
		read Tucked: string,
		-- With the name of a biome after them: a beast of there came home before it opened, and one did after that.
		read Early: string,
		read Hauled: string,
	},
	-- The first drink is asked for once the player has so many times its price, and its goal gives back this
	-- share of it.
	read DrinkFrom: number,
	read DrinkShare: number,
	-- How long a first nap is asked for in a visit before it gives way to the next goal: in sight and, once the player
	-- looked for its button in the window of the pen, by the clock. For how long who found none is sent for another
	-- beast instead.
	read NapSeconds: number,
	read NapTrySeconds: number,
	read AnotherSeconds: number,
	-- Who has this share of the price of the next biome is asked for it before a rebirth, which takes it all.
	read BiomeFirst: number,
}

-- The rebirths that take the Speed and the upgrades of the goals before them: whoever did one is past them.
local FIRST_REBIRTH = 1
local SECOND_REBIRTH = 2
-- The one after the cart of the second.
local CART_REBIRTH = 3

-- When what takes long is asked for (Types/Goal.AskFrom).
local LONG = 0.8
local ALMOST = 0.87 -- 7 of 8 and 11 of 12.
local NEVER = 1

-- What the goals up to the first rebirth pay, of the pen in seconds: they are three times as many as they were, and
-- all together keep the first two rebirths where they were (docs/balance.md).
local SHORT = 12

local RARE: Goal.Lay = table.freeze({ Species = "meadow_rare", Along = 0.2 })
-- The first Epic is for who walks slowest: it is the nearest.
local NEAR_EPIC: Goal.Lay = table.freeze({ Species = "meadow_epic", Along = 0.1 })
local EPIC: Goal.Lay = table.freeze({ Species = "meadow_epic", Along = 0.15 })
-- Those whose mother gets up behind who takes them: she needs 0.3 to run before the gate. The first one teaches, and the
-- last one is the end of all these trips and the deepest: each goes further in than the one before, but for the Tiny,
-- a rest after the first mother. Deeper than these, the first rebirth comes late (tests/balance/Trips.spec).
local KIND_MOM: Goal.Lay =
	table.freeze({ Species = "meadow_epic", Along = 0.3, Mother = "Kind" :: "Kind" })
local REAL_MOM: Goal.Lay =
	table.freeze({ Species = "meadow_epic", Along = 0.45, Mother = "Real" :: "Real" })
-- What each of the last trips goes for: no two in a row are alike (spec 015). A Crystal is a small one, which gives
-- little more than an Epic, or the pen would bring the second rebirth forward. A Shadow is never given.
local FINDS: { [string]: Goal.Lay } = {
	Golden = { Species = "meadow_epic", Along = 0.15, Mutation = "Golden" },
	Big = { Species = "meadow_epic", Along = 0.15, Size = "Large" },
	Swamp = { Species = "swamp_common", Along = 0.17 },
	Crystal = { Species = "meadow_rare", Along = 0.2, Mutation = "Crystal" },
	Tiny = { Species = "meadow_epic", Along = 0.1, Size = "Small" },
	Heavy = { Species = "swamp_uncommon", Along = 0.15 },
	BigGolden = { Species = "meadow_rare", Along = 0.3, Mutation = "Golden", Size = "Large" },
}
for _, find in FINDS do
	table.freeze(find)
end
table.freeze(FINDS)

-- One of the goals up to the first rebirth, which takes what they ask for.
local function early(id: string, kind: Goal.Kind, need: number, place: Goal.Place): Goal.Goal
	return {
		Id = id,
		Kind = kind,
		Need = need,
		Place = place,
		PassedAt = FIRST_REBIRTH,
		Seconds = SHORT,
		Skips = true,
	}
end

local List: { Goal.Goal } = {
	-- The tutorial leaves four at home, the last one golden.
	{
		Id = "beasts5",
		Kind = "beasts",
		Task = "bring",
		Need = 5,
		Place = "Beast",
		PassedAt = FIRST_REBIRTH,
		Lay = RARE,
		Seconds = SHORT,
	},
	early("speed300", "speed", 300, "Treadmill"),
	early("upgrades3", "upgrades", 3, "Upgrades"),
	early("speed1000", "speed", 1000, "Treadmill"),
	-- Who followed the trips between those has both by now, and never reads them. After that Speed: with less, the
	-- Epic that sleeps where they all do wakes up on the way home.
	early("epic", "epic", 1, "Beast"),
	early("beasts8", "beasts", 8, "Beast"),
	{ Id = "rebirth1", Kind = "rebirths", Need = 1, Place = "Rebirth" },
	{ Id = "swamp", Kind = "biome", Need = 1, Biome = "Swamp", Place = "Biomes" },
	-- The rebirth took the Speed, and the beasts of Swamp are too heavy without it.
	{ Id = "speed800", Kind = "speed", Need = 800, Place = "Treadmill", PassedAt = SECOND_REBIRTH },
	{ Id = "swampBeast", Kind = "beastOf", Need = 1, Biome = "Swamp", Place = "Beast" },
	{ Id = "rebirth2", Kind = "rebirths", Need = 2, Place = "Rebirth" },
	{ Id = "cart", Kind = "cart", Need = 1, Place = "Upgrades", PassedAt = CART_REBIRTH },
	{
		Id = "canyon",
		Kind = "biome",
		Need = 1,
		Biome = "Canyon",
		Place = "Biomes",
		AskFrom = LONG,
	},
}

local function rebirth(number: number): Goal.Goal
	return {
		Id = `rebirth{number}`,
		Kind = "rebirths",
		Need = number,
		Place = "Rebirth",
		AskFrom = LONG,
	}
end

local function biome(id: string, name: string): Goal.Goal
	return {
		Id = id,
		Kind = "biome",
		Need = 1,
		Biome = name,
		Place = "Biomes",
		AskFrom = LONG,
	}
end

local function beastOf(id: string, name: string): Goal.Goal
	return {
		Id = id,
		Kind = "beastOf",
		Need = 1,
		Biome = name,
		Place = "Beast",
	}
end

-- `askFrom`: the last kinds take hours to come by, and asking for them would leave no errand all that time.
local function species(count: number, askFrom: number): Goal.Goal
	return {
		Id = `species{count}`,
		Kind = "species",
		Need = count,
		Place = "Beast",
		AskFrom = askFrom,
	}
end

-- A trip between two goals of the list, after `after` of them, for one of `rarity` or better; nil for one like `lay`.
local function trip(id: string, after: number, rarity: Beast.Rarity?, lay: Goal.Lay): Goal.Goal
	return {
		Id = id,
		Kind = "errand",
		Task = "bring",
		Need = 1,
		Rarity = rarity,
		Place = "Beast",
		After = after,
		Lay = lay,
		PassedAt = FIRST_REBIRTH,
		Seconds = SHORT,
	}
end

-- A stretch of the treadmill between two goals of the list, after `after` of them. `id` is for one whose Speed is not
-- what it was: its mark is saved with that name, and with another who had done it would be paid again.
local function stretch(speed: number, after: number, id: string?): Goal.Goal
	return {
		Id = id or `stretch{speed}`,
		Kind = "speed",
		Need = speed,
		Place = "Treadmill",
		After = after,
		PassedAt = FIRST_REBIRTH,
		Seconds = SHORT,
		Skips = true,
	}
end

local Big: { Goal.Goal } = {
	-- Only while somebody near needs it, for a few seconds: Help! is over them (UI/World/HelpMarks).
	{ Id = "help", Kind = "help", Need = 1, Place = "Beast" },
	-- Only while one sleeps that the player can get home: first, as it does not wait for long.
	{ Id = "legendary", Kind = "legendary", Need = 1, Place = "Beast", AskFrom = NEVER },
	-- Hud/GiantBar is what asks for it, and only while one wakes up.
	{ Id = "giant", Kind = "giant", Need = 1, Place = "Beast", AskFrom = NEVER },
	-- Beside the list, right after its first goal: what is best to come back for, and nothing else tells of it. In
	-- the list it would move the goals of who is halfway, whose number is what is saved.
	{ Id = "nap", Kind = "nap", Need = 1, Place = "Pen", From = 1 },
	-- Its button is at the treadmill.
	{ Id = "drink", Kind = "drink", Need = 1, Place = "Treadmill" },
	rebirth(3),
	beastOf("canyonBeast", "Canyon"),
	{ Id = "mutant", Kind = "mutant", Need = 1, Place = "Beast" },
	{ Id = "fullPen", Kind = "fullPen", Need = 1, Place = "Beast" },
	species(8, ALMOST),
	rebirth(4),
	species(12, ALMOST),
	rebirth(5),
	biome("frost", "Frost"),
	beastOf("frostBeast", "Frost"),
	rebirth(6),
	species(16, NEVER),
	rebirth(7),
	biome("volcano", "Volcano"),
	beastOf("volcanoBeast", "Volcano"),
	rebirth(8),
	rebirth(9),
	species(20, NEVER),
	rebirth(10),
	-- Up to the first rebirth a trip goes between any two others, and no stretch of the treadmill keeps a new player
	-- from the next beast for long (spec 013). In the list they would move the goals of who is halfway.
	trip("rare1", 1, "Rare", RARE),
	trip("epic1", 2, "Epic", NEAR_EPIC),
	trip("epic2", 3, "Epic", EPIC),
	stretch(400, 3),
	trip("epic3", 3, "Epic", EPIC),
	stretch(500, 3),
	trip("epic4", 3, nil, FINDS.Golden),
	stretch(600, 3),
	trip("epic5", 3, nil, FINDS.Big),
	stretch(700, 3),
	trip("epic6", 3, nil, FINDS.Swamp),
	stretch(850, 3),
	trip("epic7", 3, nil, FINDS.Crystal),
	trip("epic8", 6, "Epic", KIND_MOM),
	stretch(1200, 6),
	trip("epic9", 6, nil, FINDS.Tiny),
	stretch(1375, 6, "stretch1400"),
	trip("epic10", 6, nil, FINDS.Heavy),
	stretch(1550, 6, "stretch1600"),
	trip("epic11", 6, nil, FINDS.BigGolden),
	stretch(1700, 6, "stretch1800"),
	trip("epic12", 6, nil, REAL_MOM),
	stretch(2000, 6),
}

-- A fetch and another thing, in turns. All of them can be done with Meadow and Swamp open, and none waits
-- for luck: with a rarity the map always has some.
local Errands: { Goal.Goal } = {
	{ Id = "home5", Kind = "errand", Need = 5, Place = "Beast", Task = "bring" },
	{ Id = "train", Kind = "errand", Need = 60, Place = "Treadmill", Task = "train" },
	{ Id = "rares3", Kind = "errand", Need = 3, Place = "Beast", Task = "bring", Rarity = "Rare" },
	{ Id = "visit1", Kind = "errand", Need = 1, Place = "Giant", Task = "visit" },
	{ Id = "swamp3", Kind = "errand", Need = 3, Place = "Beast", Task = "bring", Biome = "Swamp" },
	{ Id = "upgrade", Kind = "errand", Need = 1, Place = "Upgrades", Task = "upgrade" },
	{ Id = "epics2", Kind = "errand", Need = 2, Place = "Beast", Task = "bring", Rarity = "Epic" },
	{ Id = "visit2", Kind = "errand", Need = 1, Place = "Giant", Task = "visit" },
}
-- Not the one of the plaza, which everybody passes by.
local Visits = { "Bull", "Crocodile", "Dragon", "PolarBear", "Salamander" }
table.freeze(Visits)

for _, goals in { List, Big, Errands } do
	for _, goal in goals do
		table.freeze(goal)
	end
	table.freeze(goals)
end

local Goals: GoalsConfig = table.freeze({
	List = List,
	Big = Big,
	Errands = Errands,
	-- With Canyon next, whose coins take three quarters of an hour.
	ErrandsFrom = 12,
	-- Who goes on without the golden one of the tutorial has three at home.
	NearMost = 2,
	RewardSeconds = 30,
	RewardMin = 50,
	ErrandSeconds = 10,
	Visits = Visits,
	-- A giant lies 57 studs from the middle of the way: who passes by it sees it.
	VisitStuds = 60,
	SpareShare = 0.02,
	Deeds = table.freeze({
		Drank = "drank",
		Helped = "helped",
		Tucked = "tucked",
		Early = "early",
		Hauled = "hauled",
	}),
	DrinkFrom = 2,
	DrinkShare = 0.5,
	NapSeconds = 30,
	NapTrySeconds = 35,
	AnotherSeconds = 120,
	BiomeFirst = 0.8,
})

return Goals
