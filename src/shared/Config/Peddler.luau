--!strict
-- Peddler: when the night peddler comes, where he stops, what he brings and for how much (spec 009, K). Every
-- price is in coins, and nothing he sells is needed to go on. Starting values: docs/balance.md.
local Beast = require(script.Parent.Parent.Types.Beast)
local Peddler = require(script.Parent.Parent.Types.Peddler)

-- One of the things a shelf turns through. What it costs is the most of what its fields say.
export type Ware = {
	read Goods: Peddler.Goods,
	-- Which beast, of the farthest biome where the player already has one like it (Rules/PeddlerRules).
	read Rarity: Beast.Rarity?,
	read Mutation: Beast.Mutation?,
	read Size: Beast.Size?,
	-- Seconds of what that beast makes by itself.
	read BeastSeconds: number?,
	-- Seconds of what the pen of the player makes, and never less than Floor coins.
	read PenSeconds: number?,
	read Floor: number?,
	-- The share of the price of an Energy Drink at the player's treadmill.
	read DrinkShare: number?,
}

export type PeddlerConfig = {
	-- He comes with one of every so many nights: those whose number leaves NightTurn when divided by it.
	read EveryNights: number,
	read NightTurn: number,
	-- How long he walks from the woods to the plaza once the night falls, and back when the next one is announced.
	read ComeSeconds: number,
	read LeaveSeconds: number,
	-- Where he comes out of the woods and where he stops, on the ground, in a straight line towards the plots.
	read From: Vector2,
	read At: Vector2,
	-- Where his post is, which stays when he goes.
	read Post: Vector2,
	-- The circle where a player stands to buy, from where he stops, how wide it is and how far from its
	-- middle the server still sells.
	read Circle: Vector2,
	read CircleSize: number,
	read ReachStuds: number,
	-- How many seconds of the treadmill of the player a Speed is.
	read TrainSeconds: number,
	-- What each shelf turns through, one per visit. Their lengths have no common divisor, so that the same three things
	-- come together again only after all of them went by.
	read Shelves: { { Ware } },
}

local function ware(fields: Ware): Ware
	return table.freeze(fields)
end

local Config: PeddlerConfig = table.freeze({
	EveryNights = 3,
	NightTurn = 1,
	ComeSeconds = 10,
	LeaveSeconds = 11,
	From = Vector2.new(22, -124),
	At = Vector2.new(22, -45),
	Post = Vector2.new(32, -43),
	Circle = Vector2.new(3, 10),
	CircleSize = 7,
	ReachStuds = 9,
	TrainSeconds = 60,
	Shelves = table.freeze({
		-- Something nearly everybody can pay.
		table.freeze({
			ware({ Goods = "Speed", PenSeconds = 90, Floor = 300 }),
			ware({ Goods = "Drink", DrinkShare = 0.5 }),
		}),
		-- A beast to want.
		table.freeze({
			ware({ Goods = "Beast", Rarity = "Common", Mutation = "Golden", BeastSeconds = 400 }),
			ware({ Goods = "Beast", Rarity = "Uncommon", Size = "Large", BeastSeconds = 400 }),
			ware({ Goods = "Beast", Rarity = "Uncommon", Mutation = "Golden", BeastSeconds = 450 }),
		}),
		-- A dream: bigger and rarer beasts. Never a Crystal or a Shadow, which are for who finds them (K-D10).
		table.freeze({
			ware({ Goods = "Beast", Rarity = "Rare", Size = "Large", BeastSeconds = 900 }),
			ware({ Goods = "Chance", PenSeconds = 600, Floor = 5000 }),
			ware({ Goods = "Beast", Rarity = "Epic", Mutation = "Golden", BeastSeconds = 900 }),
			ware({
				Goods = "Beast",
				Rarity = "Rare",
				Mutation = "Golden",
				Size = "Large",
				BeastSeconds = 900,
			}),
			ware({ Goods = "Beast", Rarity = "Epic", Size = "Large", BeastSeconds = 900 }),
		}),
	}),
})

return Config
