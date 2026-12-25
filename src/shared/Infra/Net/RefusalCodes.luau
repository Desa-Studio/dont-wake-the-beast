--!strict
-- RefusalCodes: the one list of what the server can answer when it refuses an action. The words of
-- each code are checked against it, and so are the attacks of the security tests: a handler that
-- answers a new code adds it here.

export type RefusalCodesList = {
	-- What NetRouter answers to any action, before its handler or because the handler broke.
	read common: { string },
	-- What the handler of each action answers, in the order it checks: one row per action.
	read byAction: { [string]: { string } },
}

local COMMON = { "bad_request", "not_ready", "rate_limited", "in_progress", "server_error" }
table.freeze(COMMON)

local BY_ACTION: { [string]: { string } } = {
	Ping = {},
	CaptureStart = {
		"not_available",
		"locked",
		"too_far",
		"no_room",
		"vanished",
		"noticed",
		"lost_it",
	},
	CaptureFinish = {
		"no_capture",
		"not_available",
		"locked",
		"too_far",
		"no_room",
		"vanished",
		"noticed",
		"lost_it",
		"too_soon",
	},
	CaptureCancel = {},
	CalmStart = { "not_available", "busy", "no_charges", "nothing_to_calm", "too_far" },
	CalmCancel = {},
	SprintSet = {},
	SellBeast = { "not_ready", "no_such_beast", "asleep" },
	ResolveFullPen = {
		"not_ready",
		"too_far",
		"nothing_waiting",
		"still_full",
		"no_such_beast",
		"asleep",
	},
	DreamBed = {
		"not_ready",
		"no_such_beast",
		"bed_taken",
		"bed_closed",
		"no_growth",
		"not_asleep",
	},
	BuyUpgrade = { "not_ready", "max_level", "needs_cart", "no_coins" },
	TreadmillMount = { "not_ready", "carrying", "too_far" },
	TreadmillDismount = {},
	PopBubble = { "not_ready" },
	BuyEnergyDrink = { "not_ready", "no_coins" },
	Rebirth = {
		"not_ready",
		"max_rebirths",
		"carrying",
		"training",
		"needs_speed",
		"needs_coins",
	},
	CartTakeOut = { "not_ready", "no_cart", "broken", "carrying", "too_far" },
	CartPark = { "not_ready", "no_cart", "broken", "carrying", "too_far" },
	CartRepair = { "not_ready", "no_cart", "not_broken", "too_far", "no_coins" },
	BuyBiome = { "not_ready", "not_available", "already_open", "needs_previous", "no_coins" },
	BuyProduct = {
		"coming_soon",
		"busy",
		"already_owned",
		"needs_previous",
		"cart_fine",
		"calm_full",
	},
	BuyPass = { "coming_soon", "busy", "already_owned", "not_ready" },
	SecondChanceRequest = { "no_window", "coming_soon", "busy" },
	SecondChanceDecline = { "no_window", "busy" },
	PromptClosed = {},
	ClaimCollectionReward = { "not_ready", "incomplete", "already_claimed" },
	ClaimSpeciesReward = { "not_ready", "incomplete", "already_claimed" },
	SetSettings = { "not_ready" },
	ClaimGoal = { "not_ready", "wrong_goal", "incomplete" },
	RedeemCode = { "not_ready", "too_many", "unknown_code", "expired", "already_redeemed" },
	GiantCalm = { "not_available", "carrying", "too_far" },
	SetCompanion = { "not_ready", "no_such_beast" },
	BuyFromPeddler = {
		"not_ready",
		"peddler_gone",
		"too_far",
		"sold_out",
		"pen_full",
		"no_coins",
	},
}
for _, codes in BY_ACTION do
	table.freeze(codes)
end
table.freeze(BY_ACTION)

local RefusalCodes: RefusalCodesList = table.freeze({ common = COMMON, byAction = BY_ACTION })

return RefusalCodes
