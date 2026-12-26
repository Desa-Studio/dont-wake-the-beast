--!strict
-- Samples: for each action, arguments its schema takes, every optional one included. The security
-- specs spoil them one at a time. An action without a row fails Shapes.spec.

export type Args = { [string]: unknown }

export type SamplesList = {
	read args: { [string]: Args },
	-- The arguments a client may leave out, by action.
	read optional: { [string]: { string } },
}

local ARGS: { [string]: Args } = {
	Ping = {},
	CaptureStart = { beastId = "nobody" },
	CaptureFinish = { beastId = "nobody" },
	CaptureCancel = {},
	CalmStart = { targetUserId = 1 },
	CalmCancel = {},
	SprintSet = { on = false },
	SellBeast = { index = 1, species = "meadow_epic", mutation = "Golden", size = "Large" },
	ResolveFullPen = { index = 1, species = "meadow_epic", mutation = "Golden", size = "Large" },
	DreamBed = {
		index = 1,
		species = "meadow_epic",
		mutation = "Golden",
		size = "Small",
		on = true,
	},
	BuyUpgrade = { name = "Pen" },
	TreadmillMount = {},
	TreadmillDismount = {},
	PopBubble = { bubble = 1 },
	BuyEnergyDrink = {},
	Rebirth = {},
	CartTakeOut = {},
	CartPark = {},
	CartRepair = {},
	BuyBiome = { name = "Swamp" },
	BuyProduct = { key = "SpeedX2" },
	BuyPass = { key = "Vip" },
	SecondChanceRequest = {},
	SecondChanceDecline = {},
	PromptClosed = { key = "SpeedX2", isPurchased = false },
	ClaimCollectionReward = { biome = "Meadow" },
	ClaimSpeciesReward = { species = "meadow_epic" },
	SetSettings = { sound = true, music = true, effects = "Low", pajamas = true, vibration = true },
	ClaimGoal = { goal = 1 },
	RedeemCode = { code = "FAKECODE" },
	GiantCalm = { on = true },
	SetCompanion = { species = "meadow_epic", mutation = "Golden" },
	BuyFromPeddler = { visit = 1, shelf = 1 },
}

local OPTIONAL: { [string]: { string } } = {
	CalmStart = { "targetUserId" },
	SellBeast = { "mutation", "size" },
	ResolveFullPen = { "mutation", "size" },
	DreamBed = { "mutation", "size" },
	SetSettings = { "sound", "music", "effects", "pajamas", "vibration" },
	SetCompanion = { "mutation" },
}

local Samples: SamplesList = table.freeze({ args = ARGS, optional = OPTIONAL })

return Samples
