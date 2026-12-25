--!strict
-- Trip: distances, times and amounts that govern capturing a beast, its sleep bar on the way
-- home, Sprint and Calm.

-- How much of the sleep bar each hazard takes.
export type BumpsConfig = {
	read pothole: number,
	read rock: number,
	read ram: number,
	read jump: number,
	-- The bite of a mother (Config/Guards): sprinting does not double it.
	read guard: number,
}

export type TripConfig = {
	-- How late, at most, the server and each screen show where a player who moves is: who presses beside a beast,
	-- or beside who carries one, may be as far from it for the server as they run meanwhile.
	read LagSeconds: number,
	read CaptureDistance: number,
	read CaptureHoldSeconds: number,
	read LooseHoldSeconds: number,
	-- How long the client waits to ask again for a CaptureFinish the server found too soon.
	read CaptureRetrySeconds: number,
	read NoticeDistance: number,
	read NoticeSeconds: number,
	read LooseSeconds: number,
	read RespawnSeconds: number,
	-- How long who took a beast of the first biome is one of those who share that wait there.
	read HunterSeconds: number,
	-- The bar of a loose beast that somebody catches: LooseSleep when it got away awake; one that lies asleep
	-- keeps what it had, from LooseSleepLeast to LooseSleep.
	read LooseSleep: number,
	read LooseSleepLeast: number,
	-- How many beasts a player carries in their arms.
	read ArmSlots: number,
	-- The sleep bar: full, and the value at or under which the beast is restless (30 counts).
	read SleepMax: number,
	read RestlessAt: number,
	-- How much a restless beast slows its carrier down, as a share of the speed.
	read RestlessSlow: number,
	read Bumps: BumpsConfig,
	-- How many times as long as it is the game counts the way home before it sends a player for a beast: a person
	-- walks round things and takes a while to stop (spec 012, AY).
	read SendWayFactor: number,
	-- The speed factor of Sprint, and how many times a bump counts while sprinting.
	read SprintSpeed: number,
	read SprintBumpFactor: number,
	-- The share of a bump that counts while the mother of the cargo runs after the player (Config/Guards).
	read ChasedBumps: number,
	-- What a Calm gives back to the bar, how long it takes and how many a player has.
	read CalmGain: number,
	read CalmSeconds: number,
	read CalmCharges: number,
	-- For how long after a Calm that ended well another press asks for nothing: who is scared goes on pressing.
	read CalmAgainSeconds: number,
	-- For how long the server waits for who asked for a Calm to stand, longer than most take to stop
	-- (CalmSettleSeconds); and how often who holds the button asks again, before that is over.
	read CalmWaitSeconds: number,
	read CalmRepeatSeconds: number,
	-- How close a player has to be to help another one with a Calm.
	read CalmDistance: number,
	-- How many studs a player may move during a Calm before it is cancelled.
	read CalmMoveTolerance: number,
	-- A Calm asked for by who still slides, as after letting go of the stick at full speed, begins once
	-- they have gone slower than CalmRestSpeed, in studs per second, for CalmRestSeconds, if that is
	-- within CalmSettleSeconds.
	read CalmRestSpeed: number,
	read CalmRestSeconds: number,
	read CalmSettleSeconds: number,
	-- Studs per second of a loose beast that got away awake.
	read LooseRunSpeed: number,
	-- How long a loose beast that got away awake takes to get up before it runs: the longest clip
	-- `Awake` of the creatures.
	read LooseRiseSeconds: number,
	-- How far from who lost it such a beast lands, diagonally ahead and out of their way, and how
	-- many degrees to each side of that diagonal it may run off: up to 45 it never crosses it.
	read LooseDropStuds: number,
	read LooseSpreadDegrees: number,
	-- How long the server keeps the record of a beast that is Penned or Gone.
	read RecordKeepSeconds: number,
	-- The share of the speed that mud takes from whoever walks in it (decision D80).
	read MudSlow: number,
	-- How many studs each rock is widened by to count a bump, and how long the same rock does
	-- not count again.
	read RockMargin: number,
	read RockRepeatSeconds: number,
	-- How close a wild beast rams a player who carries a load, and how long before any of them
	-- rams the same player again.
	read RamReach: number,
	read RamCooldownSeconds: number,
	-- The escape window (decision D89): how long it stays open, and how long at most, from when it
	-- opened, once the player asked for a Second Chance.
	read EscapeWindowSeconds: number,
	read EscapeWindowMaxSeconds: number,
	-- How many Second Chances a new player starts with, so that they see what one does before one is offered to
	-- them for Robux (spec 012, AP). 0 gives none; whoever has theirs keeps it.
	read FreeSecondChances: number,
	-- What a Second Chance leaves, at least, in every sleep bar and in the cage of a cart.
	read SecondChanceSleep: number,
	read SecondChanceCage: number,
	-- The bar of what the tutorial protects (decision D90), or of what a Second Chance saved (D114),
	-- never goes below this, nor does a bump take any bar below it at night (spec 007, J1), nor a mother.
	read ProtectedSleep: number,
}

local Trip: TripConfig = table.freeze({
	LagSeconds = 0.75,
	CaptureDistance = 8,
	CaptureHoldSeconds = 2,
	LooseHoldSeconds = 1.5,
	CaptureRetrySeconds = 0.2,
	NoticeDistance = 12,
	NoticeSeconds = 10,
	LooseSeconds = 10,
	RespawnSeconds = 45,
	HunterSeconds = 180,
	LooseSleep = 50,
	LooseSleepLeast = 20,
	ArmSlots = 1,
	SleepMax = 100,
	RestlessAt = 30,
	RestlessSlow = 0.15,
	Bumps = table.freeze({ pothole = 8, rock = 12, ram = 20, jump = 5, guard = 8 }),
	SendWayFactor = 1.05,
	SprintSpeed = 1.4,
	SprintBumpFactor = 2,
	ChasedBumps = 0.3,
	CalmGain = 35,
	CalmSeconds = 2,
	CalmCharges = 2,
	CalmAgainSeconds = 1,
	CalmWaitSeconds = 1.8,
	CalmRepeatSeconds = 0.6,
	CalmDistance = 8,
	CalmMoveTolerance = 1,
	CalmRestSpeed = 2,
	CalmRestSeconds = 0.1,
	CalmSettleSeconds = 1.2,
	LooseRunSpeed = 10,
	LooseRiseSeconds = 1,
	LooseDropStuds = 5,
	LooseSpreadDegrees = 45,
	RecordKeepSeconds = 60,
	MudSlow = 0.4,
	RockMargin = 1.5,
	RockRepeatSeconds = 1,
	RamReach = 6,
	RamCooldownSeconds = 5,
	EscapeWindowSeconds = 10,
	EscapeWindowMaxSeconds = 30,
	FreeSecondChances = 1,
	SecondChanceSleep = 50,
	SecondChanceCage = 50,
	ProtectedSleep = 15,
})

return Trip
