--!strict
-- Guards: the mother that wakes up behind who takes a Rare or better and runs after them to the gate of
-- the biome (spec 009, L). Starting values, played by one person.
local Beast = require(script.Parent.Parent.Types.Beast)

export type GuardsConfig = {
	-- Whether mothers wake up at all.
	read Enabled: boolean,
	-- From which rarity a beast has a mother who minds, and how often she does, from 0 to 1: nobody
	-- knows whether she comes. The first one of a player always does, but only in the first biome.
	read LeastRarity: Beast.Rarity,
	read Chance: number,
	-- How far behind the player she gets up, in studs, and how long that takes: RiseSeconds behind who
	-- walks as a new player does, less behind who goes faster, and never less than LeastRiseSeconds, which
	-- has to hold the look back of Config/GuardLook.
	read StartStuds: number,
	-- How much room around her she wants there, clear of rocks and of the pieces of the map, in studs.
	read RoomStuds: number,
	read RiseSeconds: number,
	read LeastRiseSeconds: number,
	-- While she gets up the camera of the player looks back at her, so nothing on the way counts, and
	-- neither for this long after: the camera comes back later to who has a slow connection.
	read BlindSeconds: number,
	-- How fast she runs: between the pace of her prey walking with what they carry and that of their
	-- Sprint, and at most so many studs per second faster than the first. Whoever sprints always leaves
	-- her behind; who walks does not, but at the top speeds, where a Sprint adds next to nothing.
	read CloseStuds: number,
	-- The first one of a player is easy to win: she gains on who walks at most this fast, bites once and it
	-- takes nothing.
	read FirstCloseStuds: number,
	-- Once she is up, the first one of a player and any that a goal sends them to wait for who has not gone WaitStuds
	-- yet, for so long at most: they read what to do.
	read WaitSeconds: number,
	read WaitStuds: number,
	-- First she rushes, so many times as fast, until she is this near: the fast ones hear her too. She does
	-- it again after a bite.
	read RushTimes: number,
	read NearStuds: number,
	-- How close she catches them, how long she sits after a bite and how many she gives. What each one
	-- takes is Config/Trip.Bumps.guard; none takes a bar below Config/Trip.ProtectedSleep.
	read ReachStuds: number,
	read SitSeconds: number,
	read MostBites: number,
	-- How long after she woke up she goes back to sleep, wherever they are, and how long that shows.
	read TiredSeconds: number,
	read LeaveSeconds: number,
	-- Who she ran after for this long, and never caught, got away clean: they are paid what that beast makes
	-- in CleanCoinSeconds.
	read CleanSeconds: number,
	read CleanCoinSeconds: number,
	-- How often the server moves her, and how far apart are the steps of her prey she follows.
	read CheckSeconds: number,
	read TrailStuds: number,
}

local Guards: GuardsConfig = table.freeze({
	Enabled = true,
	LeastRarity = "Rare" :: Beast.Rarity,
	Chance = 0.4,
	StartStuds = 20,
	RoomStuds = 8,
	RiseSeconds = 1.6,
	LeastRiseSeconds = 1,
	BlindSeconds = 0.4,
	CloseStuds = 2.5,
	FirstCloseStuds = 1.2,
	WaitSeconds = 3,
	WaitStuds = 4,
	RushTimes = 1.6,
	NearStuds = 15,
	ReachStuds = 7,
	SitSeconds = 3,
	MostBites = 2,
	TiredSeconds = 28,
	LeaveSeconds = 2,
	CleanSeconds = 3,
	CleanCoinSeconds = 15,
	CheckSeconds = 0.1,
	TrailStuds = 2,
})

return Guards
