--!strict
-- Proof: whether a kid can still play, whatever it did before: it lets go of everything as a player who
-- wants to go on does, makes a trip, collects, trains, opens a prompt, dies and makes another trip. What
-- it cannot do is a state nobody gets out of.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Kid = require(script.Parent.Kid)
local Play = require(script.Parent.Play)

type Kid = Kid.Kid

-- How many trips it tries: a beast may be gone or taken when it gets there.
local TRIPS = 8
-- How long a new character takes to come, as in Roblox.
local RESPAWN_SECONDS = 5
-- How long it trains to see its Speed go up.
local TRAIN_SECONDS = 3

local Proof = {}

-- Lets go of what the kid was doing.
local function letGo(kid: Kid)
	if kid.player == nil then
		Kid.enter(kid)
	elseif kid.isDead then
		Kid.respawn(kid)
	end
	-- Past the rate of every action.
	Kid.wait(kid, 5)
	for _, name in { "CaptureCancel", "CalmCancel", "TreadmillDismount" } do
		Kid.ask(kid, name)
	end
	Kid.ask(kid, "SprintSet", { on = false })
	-- A window that is open ends by itself.
	Kid.wait(kid, TripConfig.EscapeWindowMaxSeconds)
	if Kid.cargoOf(kid) > 0 then
		Play.home(kid)
	end
end

-- A beast gets home: the nearest one, since a far one may well get away from a good player too.
local function canDeliver(kid: Kid): boolean
	for _ = 1, TRIPS do
		local beast = Play.nearest(kid, Play.beasts(kid))
		if beast and Play.capture(kid, beast) and Play.home(kid) then
			return true
		end
		Kid.wait(kid, 2)
	end
	return false
end

-- The pen of `kid` makes coins and the plate gives them.
local function canCollect(kid: Kid): boolean
	Kid.walkTo(kid, Kid.plotOf(kid).spawn)
	Kid.wait(kid, 3)
	local profile = Play.profileOf(kid)
	local before = if profile then profile.coins else 0
	Play.collect(kid)
	return profile ~= nil and profile.coins > before
end

local function canTrain(kid: Kid): boolean
	local profile = Play.profileOf(kid)
	local before = if profile then profile.speed else 0
	return Play.train(kid, TRAIN_SECONDS) and profile ~= nil and profile.speed > before
end

-- Every receipt of what it paid was granted.
local function gotWhatItPaid(kid: Kid): boolean
	for _, receipt in kid.receipts do
		if not (receipt.done and receipt.granted) then
			return false
		end
	end
	return true
end

-- It brings a beast home again after dying, with a new character.
local function canStartOver(kid: Kid): boolean
	Kid.die(kid)
	Kid.wait(kid, RESPAWN_SECONDS)
	Kid.respawn(kid)
	Kid.wait(kid, 1)
	return canDeliver(kid)
end

-- Runs in the thread of `kid`. Writes in `cannot` what it was not able to do.
function Proof.of(kid: Kid, cannot: { string })
	local wasCareful = kid.isCareful
	kid.isCareful = true
	letGo(kid)
	local checks: { { read name: string, read can: (kid: Kid) -> boolean } } = {
		{ name = "bring a beast home", can = canDeliver },
		{ name = "collect", can = canCollect },
		{ name = "train", can = canTrain },
		{
			name = "open a prompt",
			can = function(): boolean
				Kid.wait(kid, Shop.PromptBusySeconds)
				return Play.buy(kid, "CoinsSmall", "closes", 1)
			end,
		},
		{ name = "get what it paid", can = gotWhatItPaid },
		{ name = "play after dying", can = canStartOver },
	}
	for _, check in checks do
		if not check.can(kid) then
			table.insert(cannot, `{kid.name} cannot {check.name}:\n{table.concat(kid.story, "\n")}`)
		end
	end
	kid.isCareful = wasCareful
end

return Proof
