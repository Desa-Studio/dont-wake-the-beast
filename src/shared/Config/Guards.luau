--!strict
-- Guards: the mother that wakes up behind who takes a Rare or better and runs after them to the gate of
-- the biome (spec 009, L). A prototype, off until the team decides. Starting values, played by one person.
local Beast = require(script.Parent.Parent.Types.Beast)

export type GuardsConfig = {
	-- Whether mothers wake up at all.
	read Enabled: boolean,
	-- From which rarity a beast has a mother who minds.
	read LeastRarity: Beast.Rarity,
	-- How far behind the player she gets up, in studs, and how long that takes.
	read StartStuds: number,
	read RiseSeconds: number,
	-- How fast she runs: so many times the pace of her prey with what they carry, walking on firm ground,
	-- and at most this share of their Sprint. Whoever sprints always leaves her behind.
	read PaceShare: number,
	read SprintShare: number,
	-- How close she catches them, how long she sits after a bite and how many she gives. What each one
	-- takes is Config/Trip.Bumps.guard; none takes a bar below Config/Trip.ProtectedSleep.
	read ReachStuds: number,
	read SitSeconds: number,
	read MostBites: number,
	-- How long after she woke up she goes back to sleep, wherever they are, and how long that shows.
	read TiredSeconds: number,
	read LeaveSeconds: number,
	-- How often the server moves her, and how far apart are the steps of her prey she follows.
	read CheckSeconds: number,
	read TrailStuds: number,
}

local Guards: GuardsConfig = table.freeze({
	Enabled = false,
	LeastRarity = "Rare" :: Beast.Rarity,
	StartStuds = 20,
	RiseSeconds = 1.6,
	PaceShare = 1.2,
	SprintShare = 0.9,
	ReachStuds = 5,
	SitSeconds = 3,
	MostBites = 2,
	TiredSeconds = 28,
	LeaveSeconds = 2,
	CheckSeconds = 0.1,
	TrailStuds = 2,
})

return Guards
