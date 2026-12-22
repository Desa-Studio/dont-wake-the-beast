--!strict
-- Tutorial: the species the six steps of the first session point to and their times (decision D90).

export type TutorialConfig = {
	-- The species of the first capture and of the fifth step.
	read FirstSpecies: string,
	read RareSpecies: string,
	-- The training the fourth step asks for, as seconds on the treadmill of level 0: 150 of Speed,
	-- with which the Rare of Meadow gets home asleep.
	read TrainSeconds: number,
	-- How often the server looks at the step in course and at where it points.
	read CheckSeconds: number,
}

local Tutorial: TutorialConfig = table.freeze({
	FirstSpecies = "meadow_common",
	RareSpecies = "meadow_rare",
	TrainSeconds = 30,
	CheckSeconds = 0.5,
})

return Tutorial
