--!strict
-- Shop: what the Robux shop sells and what each thing gives (decisions D85, D87, D88, D105,
-- D139 and D142). An id of 0 is not for sale in that game: the panel says Coming soon. PlannedRobux is the price to
-- create the product with (docs/precios.md); in a published server the player only sees the one of Roblox.
-- It also says how many coins a product with nothing to do pays: change it along with the one of Roblox.
-- Write every id as a number: tools/launch writes them in this text and tools/publish reads them from it.

export type Product = {
	-- Its id in the test game and in the real one; Rules/ShopIds says which one counts.
	read TestId: number,
	read LiveId: number,
	read DisplayName: string,
	read EffectText: string,
	-- The name of its icon in UI/Assets.Icons.
	read Icon: string,
	read PlannedRobux: number,
}

-- A pack pays Seconds of what the pen makes, at least Floor coins and never more than Share of
-- what the next rebirth costs.
export type Pack = { read Seconds: number, read Floor: number, read Share: number }

export type ShopConfig = {
	-- One per Types/Shop.ProductKey.
	read Products: { [string]: Product },
	-- By Types/Shop.PassKey.
	read Passes: { [string]: Product },
	-- One per Types/Shop.CoinPack.
	read Packs: { [string]: Pack },
	-- What DoubleCoins multiplies the pen by, and the share VIP adds on top. What VIP does on the
	-- treadmill and the Speed ladder are in Config/Treadmill.
	read CoinsPass: number,
	read VipCoinsBonus: number,
	-- How often Auto Collect collects.
	read AutoCollectSeconds: number,
	-- How often the passes are read, and how soon again after a read that failed.
	read PassCheckSeconds: number,
	read PassRetrySeconds: number,
	-- How long a read of a pass may take before it counts as failed.
	read PassReadSeconds: number,
	-- A pass whose prompt closed as bought is pending this long at most, and how often it is read
	-- meanwhile.
	read PassPendingSeconds: number,
	read PassConfirmSeconds: number,
	-- The least time between two reads asked for by closes of a prompt the shop did not open.
	read PassStraySeconds: number,
	-- How long a prompt whose close never comes, or a product paid whose receipt never comes,
	-- keeps the shop busy.
	read PromptBusySeconds: number,
	-- How long a receipt waits for the session of a player who is here without one.
	read JoinWaitSeconds: number,
	-- How long the panel waits for a price before it tells the player where to see it.
	read PriceWaitSeconds: number,
	-- How many of the latest receipts a profile remembers.
	read MaxPurchaseIds: number,
	-- The color of [VIP] in the chat.
	read VipTagColor: string,
}

local PRODUCTS: { [string]: Product } = {
	SpeedX2 = table.freeze({
		TestId = 0,
		LiveId = 0,
		DisplayName = "x2 Speed",
		EffectText = "Train 2x faster, forever",
		Icon = "SpeedX2",
		PlannedRobux = 5,
	}),
	SpeedX4 = table.freeze({
		TestId = 0,
		LiveId = 0,
		DisplayName = "x4 Speed",
		EffectText = "Train 4x faster, forever",
		Icon = "SpeedX4",
		PlannedRobux = 9,
	}),
	SpeedX8 = table.freeze({
		TestId = 0,
		LiveId = 0,
		DisplayName = "x8 Speed",
		EffectText = "Train 8x faster, forever",
		Icon = "SpeedX8",
		PlannedRobux = 24,
	}),
	SpeedX16 = table.freeze({
		TestId = 0,
		LiveId = 0,
		DisplayName = "x16 Speed",
		EffectText = "Train 16x faster, forever",
		Icon = "SpeedX16",
		PlannedRobux = 39,
	}),
	SpeedX32 = table.freeze({
		TestId = 0,
		LiveId = 0,
		DisplayName = "x32 Speed",
		EffectText = "Train 32x faster, forever",
		Icon = "SpeedX32",
		PlannedRobux = 79,
	}),
	SpeedX64 = table.freeze({
		TestId = 0,
		LiveId = 0,
		DisplayName = "x64 Speed",
		EffectText = "Train 64x faster, forever",
		Icon = "SpeedX64",
		PlannedRobux = 129,
	}),
	SpeedX128 = table.freeze({
		TestId = 0,
		LiveId = 0,
		DisplayName = "x128 Speed",
		EffectText = "Train 128x faster, forever",
		Icon = "SpeedX128",
		PlannedRobux = 199,
	}),
	SpeedX256 = table.freeze({
		TestId = 0,
		LiveId = 0,
		DisplayName = "x256 Speed",
		EffectText = "Train 256x faster, forever",
		Icon = "SpeedX256",
		PlannedRobux = 299,
	}),
	CoinsSmall = table.freeze({
		TestId = 0,
		LiveId = 0,
		DisplayName = "Bag of Coins",
		EffectText = "Coins right now",
		Icon = "CoinsSmall",
		PlannedRobux = 49,
	}),
	CoinsMedium = table.freeze({
		TestId = 0,
		LiveId = 0,
		DisplayName = "Chest of Coins",
		EffectText = "Coins right now",
		Icon = "CoinsMedium",
		PlannedRobux = 199,
	}),
	CoinsLarge = table.freeze({
		TestId = 0,
		LiveId = 0,
		DisplayName = "Vault of Coins",
		EffectText = "Coins right now",
		Icon = "CoinsLarge",
		PlannedRobux = 399,
	}),
	CalmRefill = table.freeze({
		TestId = 0,
		LiveId = 0,
		DisplayName = "Calm Refill",
		EffectText = "Fill your Calm right now",
		Icon = "CalmRefill",
		PlannedRobux = 19,
	}),
	InstantRepair = table.freeze({
		TestId = 0,
		LiveId = 0,
		DisplayName = "Instant Repair",
		EffectText = "Your cart is back, right here",
		Icon = "InstantRepair",
		PlannedRobux = 29,
	}),
	SecondChance = table.freeze({
		TestId = 0,
		LiveId = 0,
		DisplayName = "Second Chance",
		EffectText = "Save a beast that woke up",
		Icon = "SecondChance",
		PlannedRobux = 39,
	}),
}
table.freeze(PRODUCTS)

local PASSES: { [string]: Product } = {
	DoubleCoins = table.freeze({
		TestId = 0,
		LiveId = 0,
		DisplayName = "2x Coins",
		EffectText = "Your pen makes double coins",
		Icon = "DoubleCoins",
		PlannedRobux = 299,
	}),
	AutoCollect = table.freeze({
		TestId = 0,
		LiveId = 0,
		DisplayName = "Auto Collect",
		EffectText = "Coins fly to you. No plate!",
		Icon = "AutoCollect",
		PlannedRobux = 149,
	}),
	Vip = table.freeze({
		TestId = 0,
		LiveId = 0,
		DisplayName = "VIP",
		EffectText = "[VIP] tag, +10% Speed and coins",
		Icon = "Vip",
		PlannedRobux = 199,
	}),
}
table.freeze(PASSES)

local PACKS: { [string]: Pack } = {
	CoinsSmall = table.freeze({ Seconds = 300, Floor = 1000, Share = 0.1 }),
	CoinsMedium = table.freeze({ Seconds = 1800, Floor = 8000, Share = 0.4 }),
	CoinsLarge = table.freeze({ Seconds = 7200, Floor = 40000, Share = 1 }),
}
table.freeze(PACKS)

local Shop: ShopConfig = table.freeze({
	Products = PRODUCTS,
	Passes = PASSES,
	Packs = PACKS,
	CoinsPass = 2,
	VipCoinsBonus = 0.1,
	AutoCollectSeconds = 3,
	PassCheckSeconds = 60,
	PassRetrySeconds = 10,
	PassReadSeconds = 30,
	PassPendingSeconds = 60,
	PassConfirmSeconds = 2,
	PassStraySeconds = 5,
	PromptBusySeconds = 60,
	JoinWaitSeconds = 10,
	PriceWaitSeconds = 4,
	MaxPurchaseIds = 300,
	VipTagColor = "#FFC43D",
})

return Shop
