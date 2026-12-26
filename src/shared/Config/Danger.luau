--!strict
-- Danger: when the game tells a player that their beast is about to wake up (Rules/DangerRules).

export type DangerConfig = {
	-- From how many seconds before the bar is empty, at the latest.
	read Seconds: number,
	-- From how many seconds before it is empty a bar says them, instead of a percent, and how many more there have to
	-- be for the number to go back up.
	read CountSeconds: number,
	read CountSlack: number,
	-- How long a player takes to do what they are told, walking on meanwhile.
	read ReactSeconds: number,
	-- What the order and the answer take to go over the network.
	read LagSeconds: number,
	-- The most a bar holds when they are told, whatever is ahead: with more, it would tire.
	read MostSleep: number,
	-- For how long at least the order to stop stays before who runs on is sent home: rubbing against a wall, it
	-- would come and go.
	read OrderSeconds: number,
}

local Danger: DangerConfig = table.freeze({
	Seconds = 6,
	CountSeconds = 10,
	CountSlack = 0.5,
	ReactSeconds = 2,
	LagSeconds = 0.2,
	MostSleep = 50,
	OrderSeconds = 1,
})

return Danger
