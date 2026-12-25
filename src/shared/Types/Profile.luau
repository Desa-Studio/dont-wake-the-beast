--!strict
-- Profile: the saved data of one player. Its template and migrations live in Rules/ProfileRules.
local Beast = require(script.Parent.Beast)
local Collection = require(script.Parent.Collection)
local Economy = require(script.Parent.Economy)
local Goal = require(script.Parent.Goal)
local Peddler = require(script.Parent.Peddler)
local Settings = require(script.Parent.Settings)

export type Profile = {
	version: number,
	createdAt: number,
	-- The pen. Saved data, so `mutation` is whatever was written until ProfileRules.validate
	-- (R001-T039) checks it on load; a `size` the game does not have is taken off there. `wakesAt` is only in
	-- the one that sleeps in the Dream Bed: when it wakes up, in seconds since the Unix epoch.
	beasts: { { species: string, mutation: string?, read size: Beast.Size?, read wakesAt: number? } },
	-- How many beasts woke up bigger in the Dream Bed, a whole number of 0 or more (spec 010).
	dreamsDone: number,
	-- The balance, always a whole number of 0 or more.
	coins: number,
	-- The coins the pen had made and nobody collected when it was last settled, at `settledAt`.
	uncollected: number,
	-- When the pen was last settled, in seconds since the Unix epoch; 0 when it never was (D63).
	settledAt: number,
	upgrades: Economy.UpgradeLevels,
	-- The Speed trained on the treadmill, a finite number of 0 or more (decision D74).
	speed: number,
	-- How many rebirths the player did, a whole number from 0 to the rows of Config/Rebirth.
	rebirths: number,
	-- When the Energy Drink ends, in seconds since the Unix epoch; 0 when there is none (D72).
	drinkUntil: number,
	-- The biomes bought, without Meadow: names of Types/Biome.Names, never twice (decision D79).
	biomes: { string },
	-- Whether the cart was left broken; a parked one is not saved (decision D79).
	cartBroken: boolean,
	-- The steps of the Speed ladder bought, from 0 to 8 (decisions D92 and D139).
	speedStep: number,
	-- The Second Chances not used yet, a whole number of 0 or more: paid, given or the one a player starts with.
	secondChances: number,
	-- The steps of the tutorial done, from 0 to 6.
	tutorialStep: number,
	-- The PurchaseId of the latest receipts granted, the oldest first (decision D86).
	purchaseIds: { string },
	-- Every species and mutation the player delivered (decision D95); a species that this server does
	-- not have stays.
	collection: Collection.Obtained,
	-- The biomes whose reward the player collected.
	collectionClaimed: { [string]: boolean },
	settings: Settings.Settings,
	-- How many goals after the tutorial the player collected, a whole number of 0 or more (spec 006).
	goalsDone: number,
	-- What of `collection` still has its reward to collect (spec 007).
	collectionDue: Collection.Obtained,
	-- The codes used, never twice, 50 at most (spec 007).
	codes: { string },
	-- How many friends who came by the player's invitation they were paid for, from 0 to 10, and whether the
	-- player came by one and was counted already. Never who.
	referrals: number,
	wasReferred: boolean,
	-- The beast that follows the player, as "species" or "species:mutation"; "" is the best of the pen.
	companion: string,
	-- What the player did of the goals past those `goalsDone` counts (spec 009).
	goalTally: Goal.Tally,
	-- What the player bought in the last visit of the night peddler they bought in; visit 0 when in none.
	peddler: Peddler.Bought,
	-- Whether a mother ran after the player already (spec 009, L); nil until then. It has no version of its
	-- own: without it, or with anything but true, the next one is their first.
	metMom: boolean?,
	-- Whether the player popped a bubble of the treadmill already (spec 012, AZ); nil until then. As `metMom`,
	-- it has no version of its own.
	metBubble: boolean?,
	-- What the player was told to watch on the ground, by the names of Types/Trip.Obstacle (spec 011, AH);
	-- nil until the first. As `metMom`, it has no version of its own.
	metHazards: { [string]: boolean }?,
	-- Whether the next Second Chance spent is the one the player started with (spec 012, AP); nil once it was, and
	-- for who played before there was one. As `metMom`, it has no version of its own.
	freeChance: boolean?,
}

return {}
