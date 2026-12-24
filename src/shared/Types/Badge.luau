--!strict
-- Badge: the badges of the game by name, what tells whether a player earned one and what the server
-- needs of Roblox to give them (spec 007, I1).
local Collection = require(script.Parent.Collection)

export type BadgeName =
	"FirstBeast"
	| "FirstRebirth"
	| "OpenSwamp"
	| "OpenCanyon"
	| "OpenFrost"
	| "OpenVolcano"
	| "FirstCrystal"
	| "FirstShadow"
	| "FirstLegendary"
	| "FullPen"
	| "GiantCalmed"
	| "AllBeasts"

-- What the server knows of a player that earns badges. `GiantCalmed` is not here: it is a moment, and
-- who sees it asks for the badge.
export type Facts = {
	read collection: Collection.Obtained,
	read rebirths: number,
	read biomes: { string },
	read isPenFull: boolean,
}

-- Roblox's badges, by name and never by id: Infra/BadgeDesk in the game.
export type Desk = {
	-- Whether the badge was made in Roblox.
	read exists: (name: BadgeName) -> boolean,
	-- Which badges the player with that UserId has. Yields and may throw.
	read ownedOf: (userId: number) -> { BadgeName },
	-- Gives a badge; false when Roblox did not, as with one the player has. Yields and may throw.
	read award: (userId: number, name: BadgeName) -> boolean,
}

-- What Badges offers its peers. The session type comes as `S`, as in Types/Economy.
export type BadgesApi<S> = {
	-- Gives the player the badge `name`, soon and once. Never yields and never throws: a badge without
	-- an id in Config/Badges, a name nobody knows or a player who is leaving changes nothing.
	read award: (session: S, name: BadgeName) -> (),
}

-- Every badge, in the order the page of the game lists them.
local Names: { BadgeName } = {
	"FirstBeast",
	"FirstRebirth",
	"FullPen",
	"OpenSwamp",
	"OpenCanyon",
	"OpenFrost",
	"OpenVolcano",
	"FirstCrystal",
	"FirstShadow",
	"FirstLegendary",
	"GiantCalmed",
	"AllBeasts",
}
table.freeze(Names)

return { Names = Names }
