--!strict
-- Peddler: what the night peddler sells and where he is, for PeddlerRules, his service and the clients
-- (spec 009, K).
local Beast = require(script.Parent.Beast)
local Packages = require(script.Parent.Packages)

type Signal<T...> = Packages.Signal<T...>

-- Drink: an Energy Drink. Speed: a minute of the treadmill at once. Chance: a Second Chance to keep. Beast: one for the pen.
export type Goods = "Drink" | "Speed" | "Chance" | "Beast"

-- One of the things on sale in a visit, for one player.
export type Offer = {
	read goods: Goods,
	read price: number,
	-- The beast of a Beast.
	read species: string?,
	read mutation: Beast.Mutation?,
	read size: Beast.Size?,
	-- How much Speed a Speed gives.
	read amount: number?,
	read isSold: boolean,
}

-- What a player finds in the visit `visit`, which is the number of the night he came with: one offer per shelf; and
-- whether they never bought anything from him before that visit.
export type StockView = { read visit: number, read offers: { Offer }, read isNew: boolean? }

-- What a player bought in the last visit they bought in: the numbers of the shelves.
export type Bought = { visit: number, shelves: { number } }

-- Away: only his post is there. Coming: he walks in from the woods. Open: he sells. Leaving: he walks back.
export type Phase = "Away" | "Coming" | "Open" | "Leaving"

export type Moment = {
	read phase: Phase,
	-- The visit there is, or the next one.
	read visit: number,
	-- How much of the phase went by, from 0 to 1; 0 while he is away.
	read share: number,
	-- When he is there to sell, and until when, in seconds of the clock of the night.
	read opensAt: number,
	read closesAt: number,
}

-- What the service of the peddler offers its peers.
export type PeddlerApi<S> = {
	-- Fires with what a player has just bought from him.
	read Bought: Signal<S, Offer>,
}

-- What the controller of the peddler offers its peers; ClientContext wraps it.
export type PeddlerControlsApi = {
	-- Where he is, as of the last frame.
	read moment: () -> Moment,
	-- Whether he comes at all: the team may have switched him off (spec 011, AD).
	read comes: () -> boolean,
	-- What he sells this player in the visit there is, or nil when he does not sell now.
	read stock: () -> StockView?,
	-- Seconds left until he closes, and until he opens again; never below 0.
	read toClose: () -> number,
	read toOpen: () -> number,
	-- Asks the server for what is on shelf `shelf`.
	read buy: (shelf: number) -> (),
	read isWaiting: (shelf: number) -> boolean,
	-- Fires when what `stock` or `isWaiting` answer may have changed.
	read Changed: Signal<>,
	-- Fires with the moment in which a phase begins; never for the one the client starts in.
	read PhaseChanged: Signal<Moment>,
	-- Fires with the shelf and what was on it once the player has it.
	read Bought: Signal<number, Offer>,
	-- Fires with the code of the server's refusal of a purchase.
	read Refused: Signal<string>,
}

return {}
