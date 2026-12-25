--!strict
-- Births: how a beast comes to the world in front of a player: it grows out of the ground, or fades in for
-- who asked Roblox for less motion. Its puff is one of Config/EffectLooks.Bursts for each biome.

export type BirthsConfig = {
	-- The attribute of its model that says when it was born, in the time all the clients share.
	read Attribute: string,
	-- How long after that it still counts as just born for a client that sees it for the first time.
	read NewSeconds: number,
	-- How near the camera it has to be, and how far to a side of where it looks for each stud ahead, with
	-- some studs more: the widest phone sees 1.5.
	read Studs: number,
	read Slope: number,
	read Margin: number,
	-- How long it waits at most, as a sprout nobody notices, for its mesh to be there to be seen
	-- (Config/CreatureView.FirstSeenSeconds): its eyes would come before it.
	read MostWaitSeconds: number,
	-- How long it grows, from which share of its size, and how much it goes over it on the way (the
	-- overshoot of a "back" easing: 1.7 is 10 %).
	read GrowSeconds: number,
	read From: number,
	read Overshoot: number,
	read FadeSeconds: number,
	-- How long after it was born the server lets it block the way: the longest it takes to be whole, and
	-- some more for a client that hears of it late; and how near nobody may be then. That is what a beast and
	-- a player take up, and how far who runs gets before the server hears of it.
	read SolidSeconds: number,
	read ClearStuds: number,
}

local Births: BirthsConfig = table.freeze({
	Attribute = "BornAt",
	NewSeconds = 2,
	Studs = 120,
	Slope = 1.6,
	Margin = 6,
	MostWaitSeconds = 1.5,
	GrowSeconds = 0.4,
	From = 0.08,
	Overshoot = 1.4,
	FadeSeconds = 0.3,
	SolidSeconds = 2.5,
	ClearStuds = 10,
})

return Births
