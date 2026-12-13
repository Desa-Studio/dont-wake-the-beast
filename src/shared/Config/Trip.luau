--!strict
-- Trip: distances and times that govern capturing a beast and carrying it home.

export type TripConfig = {
	read CaptureDistance: number,
	read CaptureHoldSeconds: number,
	read LooseHoldSeconds: number,
	-- How long the client waits to ask again for a CaptureFinish the server found too soon.
	read CaptureRetrySeconds: number,
	read NoticeDistance: number,
	read NoticeSeconds: number,
	read LooseSeconds: number,
	read RespawnSeconds: number,
	read LooseSleep: number,
	-- How many beasts a player carries in their arms.
	read ArmSlots: number,
}

local Trip: TripConfig = table.freeze({
	CaptureDistance = 8,
	CaptureHoldSeconds = 2,
	LooseHoldSeconds = 1.5,
	CaptureRetrySeconds = 0.2,
	NoticeDistance = 12,
	NoticeSeconds = 10,
	LooseSeconds = 10,
	RespawnSeconds = 45,
	LooseSleep = 50,
	ArmSlots = 1,
})

return Trip
