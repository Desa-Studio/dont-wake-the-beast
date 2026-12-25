--!strict
-- Actions: every action a client can ask the server for. NetRouter refuses any name that is not
-- declared here, and checks each call against what its entry says.
local Beast = require(script.Parent.Parent.Parent.Types.Beast)
local Biome = require(script.Parent.Parent.Parent.Types.Biome)
local Economy = require(script.Parent.Parent.Parent.Types.Economy)
local Settings = require(script.Parent.Parent.Parent.Types.Settings)
local Shop = require(script.Parent.Parent.Parent.Types.Shop)
local Codes = require(script.Parent.Parent.Parent.Config.Codes)
local EconomyConfig = require(script.Parent.Parent.Parent.Config.Economy)
local Goals = require(script.Parent.Parent.Parent.Config.Goals)
local Peddler = require(script.Parent.Parent.Parent.Config.Peddler)
local Schema = require(script.Parent.Schema)

export type Action = {
	-- The arguments the action takes; a payload with any other key is refused.
	read args: Schema.Fields,
	-- Whether a payload without any argument is refused, for an action whose arguments may each be
	-- left out.
	read needsOne: boolean?,
	-- { capacity, seconds }: a burst of `capacity` calls per player, refilled over `seconds`.
	read rate: { number },
	-- Whether it changes state: such an action needs an opId and never runs twice for the same one.
	read mutating: boolean,
}

-- A beast of the pen as the client names it: the species, the mutation and the size guard the
-- index, and a handler reads `mutation` and `size` back as their types once these checks accepted
-- them (decisions D66 and D96).
local species = Schema.id()
-- Reason: Schema.enum takes plain strings; these lists hold only string literals.
local mutation = Schema.optional(Schema.enum(Beast.Mutations :: { string }))
local size = Schema.optional(Schema.enum(Beast.Sizes :: { string }))

-- Every biome but the first, which is always open: those a player may ask to open.
local BUYABLE_BIOMES: { string } = table.clone(Biome.Names :: { string })
table.remove(BUYABLE_BIOMES, 1)
table.freeze(BUYABLE_BIOMES)

-- Every product but the Second Chance, which the player asks for in the escape window alone.
local BUYABLE_PRODUCTS: { string } = {}
for _, key in Shop.ProductKeys do
	if key ~= "SecondChance" then
		table.insert(BUYABLE_PRODUCTS, key)
	end
end
table.freeze(BUYABLE_PRODUCTS)

local Actions: { [string]: Action } = {
	Ping = { args = {}, rate = { 5, 5 }, mutating = false },
	-- Holding next to a beast: start, then finish once the hold is complete, or cancel.
	CaptureStart = { args = { beastId = Schema.id() }, rate = { 4, 2 }, mutating = true },
	CaptureFinish = { args = { beastId = Schema.id() }, rate = { 4, 2 }, mutating = true },
	CaptureCancel = { args = {}, rate = { 4, 2 }, mutating = false },
	-- Calms the player's own cargo, or helps the player with `targetUserId`; spends a charge.
	CalmStart = {
		args = { targetUserId = Schema.optional(Schema.int(1, 2 ^ 53)) },
		-- Who is scared presses many times, and who holds the button goes on asking.
		rate = { 6, 2 },
		mutating = true,
	},
	CalmCancel = { args = {}, rate = { 4, 2 }, mutating = false },
	-- Turns Sprint on or off.
	SprintSet = { args = { on = Schema.bool() }, rate = { 10, 2 }, mutating = false },
	-- Sells the beast at `index` of the player's pen, from anywhere.
	SellBeast = {
		args = {
			index = Schema.int(1, EconomyConfig.PenMax),
			species = species,
			mutation = mutation,
			size = size,
		},
		rate = { 4, 2 },
		mutating = true,
	},
	-- Puts the beast at `index` of the player's pen in the Dream Bed, or takes it out of it before its time
	-- (spec 010, P).
	DreamBed = {
		args = {
			index = Schema.int(1, EconomyConfig.PenMax),
			species = species,
			mutation = mutation,
			size = size,
			on = Schema.bool(),
		},
		rate = { 4, 2 },
		mutating = true,
	},
	-- With the pen full, in the own delivery zone: sells the beast that arrives (`index` 0) or the
	-- one at `index` of the pen, to make room for it.
	ResolveFullPen = {
		args = {
			index = Schema.int(0, EconomyConfig.PenMax),
			species = species,
			mutation = mutation,
			size = size,
		},
		rate = { 4, 2 },
		mutating = true,
	},
	-- Buys the next level of an upgrade; the server works out the price.
	BuyUpgrade = {
		-- Reason: Schema.enum takes plain strings; these lists hold only string literals.
		args = { name = Schema.enum(Economy.UpgradeNames :: { string }) },
		rate = { 4, 2 },
		mutating = true,
	},
	-- Gets on the player's own treadmill, or off it; the server checks where the player is.
	TreadmillMount = { args = {}, rate = { 4, 2 }, mutating = false },
	TreadmillDismount = { args = {}, rate = { 4, 2 }, mutating = false },
	-- Pops bubble `bubble` of the training in progress (spec 009): the server knows which one is out and what
	-- it gives, and pays each once.
	PopBubble = { args = { bubble = Schema.int(1, 2 ^ 53) }, rate = { 3, 6 }, mutating = true },
	-- Buys an Energy Drink at the price of the player's treadmill level (decision D72).
	BuyEnergyDrink = { args = {}, rate = { 4, 2 }, mutating = true },
	-- Rebirths when the player meets the next row of Config/Rebirth (decision D73).
	Rebirth = { args = {}, rate = { 2, 5 }, mutating = true },
	-- Takes the player's cart out hitched, or parks it, on the player's own plot (decision D77).
	CartTakeOut = { args = {}, rate = { 4, 2 }, mutating = false },
	CartPark = { args = {}, rate = { 4, 2 }, mutating = false },
	-- Pays to bring a broken cart back now; the server works out the price.
	CartRepair = { args = {}, rate = { 4, 2 }, mutating = true },
	-- Opens a biome after the first for coins (decision D78); the server works out the price.
	BuyBiome = { args = { name = Schema.enum(BUYABLE_BIOMES) }, rate = { 4, 2 }, mutating = true },
	-- Asks for the Roblox prompt of a product or a pass, by key (decision D85). An ok says that the
	-- prompt opened, never that the player bought it: only a receipt or a read of the pass does.
	BuyProduct = {
		args = { key = Schema.enum(BUYABLE_PRODUCTS) },
		rate = { 3, 3 },
		mutating = true,
	},
	BuyPass = {
		-- Reason: Schema.enum takes plain strings; this list holds only string literals.
		args = { key = Schema.enum(Shop.PassKeys :: { string }) },
		rate = { 3, 3 },
		mutating = true,
	},
	-- The same for a Second Chance, while the escape window is open (decision D89).
	SecondChanceRequest = { args = {}, rate = { 3, 3 }, mutating = true },
	-- The player does not want it: the window ends now, and not when its time is up (decision D144).
	SecondChanceDecline = { args = {}, rate = { 3, 3 }, mutating = true },
	-- The player says that their own prompt of a product closed, which only ends its wait: what they paid
	-- comes as a receipt. Said twice, the second finds nothing open.
	PromptClosed = {
		-- Reason: Schema.enum takes plain strings; this list holds only string literals.
		args = {
			key = Schema.enum(Shop.ProductKeys :: { string }),
			isPurchased = Schema.bool(),
		},
		rate = { 6, 2 },
		mutating = false,
	},
	-- Asks for the coins of a biome whose four species were delivered, once in a lifetime (decision
	-- D95); the server works out how many.
	ClaimCollectionReward = {
		-- Reason: Schema.enum takes plain strings; this list holds only string literals.
		args = { biome = Schema.enum(Biome.Names :: { string }) },
		rate = { 3, 3 },
		mutating = true,
	},
	-- Asks for the coins of a species: those of each of its forms delivered for the first time and not
	-- collected yet (spec 007). The server works out how many.
	ClaimSpeciesReward = { args = { species = species }, rate = { 4, 2 }, mutating = true },
	-- Saves the settings that come, one at least, over those the player has: a change made before
	-- the saved ones reached the client cannot undo the others (decision D98).
	SetSettings = {
		args = {
			sound = Schema.optional(Schema.bool()),
			music = Schema.optional(Schema.bool()),
			-- Reason: as in ClaimCollectionReward.
			effects = Schema.optional(Schema.enum(Settings.EffectsChoices :: { string })),
			pajamas = Schema.optional(Schema.bool()),
			vibration = Schema.optional(Schema.bool()),
		},
		needsOne = true,
		rate = { 5, 5 },
		mutating = true,
	},
	-- Asks for the coins of the goal in course, by its place in the list (spec 006): a second press that
	-- arrives late never takes the next one. Those of spec 009 go on after the list. The server checks that it is met and works out the coins.
	ClaimGoal = {
		args = { goal = Schema.int(1, #Goals.List + #Goals.Big + #Goals.Errands) },
		rate = { 4, 2 },
		mutating = true,
	},
	-- Asks for what a gift code gives (spec 007). Only the server knows the codes, and it makes whoever
	-- types wrong ones wait: this rate is only against a flood.
	RedeemCode = {
		args = { code = Schema.id(Codes.MaxLength) },
		rate = { 3, 3 },
		mutating = true,
	},
	-- Calms the giant that wakes up, or stops (spec 007, G1): the server looks at where the player is and
	-- counts their seconds itself.
	GiantCalm = { args = { on = Schema.bool() }, rate = { 6, 2 }, mutating = false },
	-- Has a beast of the own pen follow the player (spec 007, M1): one of `species` and `mutation`.
	SetCompanion = {
		args = { species = species, mutation = mutation },
		rate = { 4, 2 },
		mutating = true,
	},
	-- Buys what is on a shelf of the night peddler, by his side (spec 009, K). `visit` is the one the player sees:
	-- a press that arrives late never takes something of the next one. The server works out the price.
	BuyFromPeddler = {
		args = { visit = Schema.int(1, 2 ^ 53), shelf = Schema.int(1, #Peddler.Shelves) },
		rate = { 4, 2 },
		mutating = true,
	},
	-- There is no TutorialAdvance: the server sees each step done itself (decision D90).
	-- There is no CollectCoins: the server sees a player on their plate itself (decision D62).
}

for _, action in Actions do
	table.freeze(action.args)
	table.freeze(action.rate)
	table.freeze(action)
end
table.freeze(Actions)

return Actions
