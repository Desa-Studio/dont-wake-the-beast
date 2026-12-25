--!strict
-- WildLook: how each client makes a wild beast move over the drawing of its species: the
-- legs it stands on, its gallop and how it turns round at the ends of its patrol. Starting
-- values, pending the team's approval.

export type WildLookConfig = {
	-- The size of each of its four legs, in studs, and how much darker than its body they are, as a
	-- share of the colour.
	read LegSize: Vector3,
	read LegShade: number,
	-- How far in from the corners of its body the legs hang, in studs.
	read LegInset: number,
	-- How far its legs swing to each side, in degrees, and how fast its gallop goes, in radians per
	-- second.
	read SwingDegrees: number,
	read GallopSpeed: number,
	-- How high it bobs in the gallop, in studs, and how far its body tips, in degrees.
	read BobStuds: number,
	read TipDegrees: number,
	-- How long it takes to turn round.
	read TurnSeconds: number,
	-- Up to EveryFrameStuds from the camera it moves in every frame; from there to StillStuds, in one of
	-- every two; and farther, where it is a dozen pixels tall, it holds still until the camera comes back.
	read EveryFrameStuds: number,
	read StillStuds: number,
}

local WildLook: WildLookConfig = table.freeze({
	LegSize = Vector3.new(0.9, 1.6, 0.9),
	LegShade = 0.35,
	LegInset = 0.6,
	SwingDegrees = 38,
	GallopSpeed = 14,
	BobStuds = 0.4,
	TipDegrees = 5,
	TurnSeconds = 0.4,
	EveryFrameStuds = 120,
	StillStuds = 300,
})

return WildLook
