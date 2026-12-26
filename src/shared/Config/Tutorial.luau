--!strict
-- Tutorial: the species the seven steps of the first session point to and their times (decision D90).

export type TutorialConfig = {
	-- The species of the first capture, of the fourth step and of the sixth.
	read FirstSpecies: string,
	read SecondSpecies: string,
	read RareSpecies: string,
	-- The training the fifth step asks for, as seconds on the treadmill of level 0: 150 of Speed,
	-- with which the Rare of Meadow gets home asleep.
	read TrainSeconds: number,
	-- How often the server looks at the step in course and at where it points.
	read CheckSeconds: number,
	-- How far from what is solid the way to the target goes, in studs: a character, 2 wide, and a
	-- little more.
	read WayRoom: number,
	-- How far it goes for who is where that much does not fit: half a character.
	read LeastRoom: number,
	-- Where the first beast of each new player sleeps, as a share of the strip of the first biome: past half
	-- of its potholes and between two rows of them.
	read FirstAlong: number,
	-- The same for the Uncommon of the fourth step, between two other rows, and for the Rare of the sixth, past them
	-- all: near enough for a new player to have the golden one home about three minutes after they came.
	read SecondAlong: number,
	read RareAlong: number,
	-- The Rare with a mutation that waits, after the last step, for who has just done it: how deep it sleeps, how
	-- many times it comes for who loses it, how long it waits each time for who does not go for it, from how near,
	-- in studs, it stays, and with how many beasts in the pen it is not for a player any more.
	read GoldenAlong: number,
	read GoldenTries: number,
	read GoldenSeconds: number,
	read GoldenNear: number,
	read GoldenBeasts: number,
	-- Farther than this from their first beast, in studs, the player reads how to get there.
	read FarStuds: number,
}

local Tutorial: TutorialConfig = table.freeze({
	FirstSpecies = "meadow_common",
	SecondSpecies = "meadow_uncommon",
	RareSpecies = "meadow_rare",
	TrainSeconds = 30,
	CheckSeconds = 0.5,
	WayRoom = 2.5,
	LeastRoom = 1,
	FirstAlong = 0.1,
	SecondAlong = 0.146,
	RareAlong = 0.2,
	GoldenAlong = 0.1,
	GoldenTries = 2,
	GoldenSeconds = 180,
	GoldenNear = 60,
	GoldenBeasts = 5,
	FarStuds = 30,
})

return Tutorial
