--!strict
-- AnyRequest: a request a client can send, of any action, with arguments its schema takes and that often
-- make sense: the beast beside the player, one of their pen. Mayhem and the players of tests/playtest ask
-- with it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local Actions = require(ReplicatedStorage.Shared.Infra.Net.Actions)
local PeddlerRules = require(ReplicatedStorage.Shared.Rules.PeddlerRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Biome = require(ReplicatedStorage.Shared.Types.Biome)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local ShopTypes = require(ReplicatedStorage.Shared.Types.Shop)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

type Session = Context.Session
type Args = { [string]: unknown }

-- Who asks: the server they are in, their luck, and the ids of the players they may name.
export type Asker = {
	read h: ServerHarness.Harness,
	read rng: Random,
	read ids: { number },
}

local PRODUCTS = { "SpeedX2", "SpeedX4", "SecondChance", "CoinsSmall", "InstantRepair" }
-- Made-up gift codes: the first two work and nobody has the last one.
local CODES = { "FAKEONE", "FAKETWO", "FAKENONE" }
local SPECIES = { "meadow_common", "meadow_rare", "meadow_epic", "swamp_common", "canyon_rare" }
-- How long the codes last, in seconds.
local CODE_SECONDS = 86400

local AnyRequest = {}

AnyRequest.PRODUCTS = PRODUCTS
AnyRequest.CODES = CODES
AnyRequest.SPECIES = SPECIES

-- Every action, in order.
local NAMES: { string } = {}
for name in Actions do
	table.insert(NAMES, name)
end
table.sort(NAMES)
AnyRequest.NAMES = NAMES

-- One of `list`, by the luck of `rng`.
function AnyRequest.pick<T>(rng: Random, list: { T }): T
	return list[rng:NextInteger(1, #list)]
end

local function pick<T>(asker: Asker, list: { T }): T
	return AnyRequest.pick(asker.rng, list)
end

-- Puts everything on sale in the server of `h` and publishes the two codes that work.
function AnyRequest.openShop(h: ServerHarness.Harness)
	for _, key in ShopTypes.ProductKeys do
		h.marketplace:sell(key)
	end
	for _, key in ShopTypes.PassKeys do
		h.marketplace:sell(key)
	end
	local endsAt = h.wallNow() + CODE_SECONDS
	h.giftCodes:publish({
		[CODES[1]] = { share = 1, endsAt = endsAt },
		[CODES[2]] = { chances = 1, endsAt = endsAt },
	})
end

-- An id of a beast: one near the player, any of the world, or one nobody has.
function AnyRequest.beastId(asker: Asker, session: Session): string
	local position = asker.h.ctx.Movement.positionOf(session) or Vector3.zero
	local all = asker.h.ctx.Beasts.all()
	if #all == 0 or asker.rng:NextNumber() < 0.1 then
		return "nobody"
	elseif asker.rng:NextNumber() < 0.2 then
		return pick(asker, all).id
	end
	table.sort(all, function(a: Beast.Record, b: Beast.Record): boolean
		return (a.position - position).Magnitude < (b.position - position).Magnitude
	end)
	return all[1].id
end

-- One beast of the pen as the client names it, at its place or at another.
function AnyRequest.penArgs(asker: Asker, session: Session, first: number): Args
	local entries = asker.h.ctx.Pen.entriesOf(session)
	local index = asker.rng:NextInteger(first, math.max(1, #entries))
	local entry: Economy.PenEntry = entries[index] or { species = pick(asker, SPECIES) }
	return { index = index, species = entry.species, mutation = entry.mutation, size = entry.size }
end

-- One beast of the pen into the Dream Bed or, less often, out of it.
local function dream(asker: Asker, session: Session): Args
	local args = AnyRequest.penArgs(asker, session, 1)
	args.on = asker.rng:NextNumber() < 0.7
	return args
end

-- Something of the visit of the night peddler that there is or of the next one.
local function fromPeddler(asker: Asker): Args
	local visit = PeddlerRules.at(asker.h.ctx.Night.now()).visit
	return { visit = visit, shelf = asker.rng:NextInteger(1, 3) }
end

-- The goal in course of the list, or any of those past it (spec 009).
local function goalOf(asker: Asker, session: Session): number
	local profile, listed = session.profile, #Goals.List
	if asker.rng:NextNumber() < 0.5 then
		return asker.rng:NextInteger(listed + 1, listed + #Goals.Big + #Goals.Errands)
	end
	return if profile then math.min(profile.goalsDone + 1, listed) else 1
end

-- Arguments for `name` that its schema takes.
function AnyRequest.argsOf(asker: Asker, session: Session, name: string): Args
	if name == "CaptureStart" or name == "CaptureFinish" then
		return { beastId = AnyRequest.beastId(asker, session) }
	elseif name == "CalmStart" then
		return if asker.rng:NextNumber() < 0.5
			then {}
			else { targetUserId = pick(asker, asker.ids) }
	elseif name == "SellBeast" or name == "ResolveFullPen" then
		return AnyRequest.penArgs(asker, session, if name == "SellBeast" then 1 else 0)
	elseif name == "DreamBed" then
		return dream(asker, session)
	elseif name == "BuyUpgrade" then
		-- Reason: as plain texts, to choose one.
		return { name = pick(asker, Economy.UpgradeNames :: { string }) }
	elseif name == "RedeemCode" then
		return { code = pick(asker, CODES) }
	elseif name == "BuyBiome" then
		return { name = Biome.Names[asker.rng:NextInteger(2, #Biome.Names)] }
	elseif name == "BuyProduct" then
		return {
			key = pick(
				asker,
				{ "SpeedX2", "SpeedX4", "CoinsSmall", "InstantRepair", "CalmRefill" }
			),
		}
	elseif name == "BuyPass" then
		return { key = pick(asker, ShopTypes.PassKeys :: { string }) }
	elseif name == "PromptClosed" then
		return { key = pick(asker, PRODUCTS), isPurchased = asker.rng:NextNumber() < 0.5 }
	elseif name == "ClaimCollectionReward" then
		return { biome = pick(asker, Biome.Names :: { string }) }
	elseif name == "ClaimSpeciesReward" then
		return { species = pick(asker, SPECIES) }
	elseif name == "SetCompanion" then
		local entry = AnyRequest.penArgs(asker, session, 1)
		return { species = entry.species, mutation = entry.mutation }
	elseif name == "BuyFromPeddler" then
		return fromPeddler(asker)
	elseif name == "SprintSet" or name == "GiantCalm" then
		return { on = asker.rng:NextNumber() < 0.5 }
	elseif name == "SetSettings" then
		return { music = asker.rng:NextNumber() < 0.5 }
	elseif name == "PopBubble" then
		return { bubble = asker.rng:NextInteger(1, 3) }
	elseif name == "ClaimGoal" then
		return { goal = goalOf(asker, session) }
	end
	return {}
end

return AnyRequest
