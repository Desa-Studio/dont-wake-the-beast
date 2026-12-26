--!strict
-- Collection: owns `profile.collection`, `collectionClaimed` and `collectionDue`: the species and
-- mutations a player delivered, the rewards of the biomes they completed (decision D95) and what of the
-- first has its own reward to collect (spec 007). It publishes them under `collection` and
-- `collectionDue`, and answers ClaimCollectionReward and ClaimSpeciesReward, which pay each thing once.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Collection)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local CollectionRules = require(ReplicatedStorage.Shared.Rules.CollectionRules)
local CollectionTypes = require(ReplicatedStorage.Shared.Types.Collection)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local Result = require(ReplicatedStorage.Shared.Types.Result)

type ServerContext = Context.ServerContext
type Session = Context.Session

local SCOPE = "Collection"

local noted: Packages.Signal<Session, string, CollectionTypes.Form> = Signal.new()

local Collection = {}

Collection.name = "Collection"

-- Fires when a delivery brings a species or a mutation the player did not have. What the pen puts
-- back when a session opens is not news and does not fire it.
Collection.Noted = noted

local ctx: ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()

local function readyProfile(session: Session): Profile.Profile?
	return if session.state == "ready" then session.profile else nil
end

-- What the client of a player with `profile` sees. The rewards are copied, since a claim writes on
-- them; `profile.collection` never changes inside: each note puts a new table in its place.
local function viewOf(profile: Profile.Profile): CollectionTypes.CollectionView
	return { obtained = profile.collection, claimed = table.clone(profile.collectionClaimed) }
end

-- Tells the client of `session` what `profile` has and what waits to be collected.
local function publish(session: Session, profile: Profile.Profile)
	ctx.PlayerStateSync.set(session, "collection", viewOf(profile))
	-- As the collection, it never changes inside.
	ctx.PlayerStateSync.set(session, "collectionDue", profile.collectionDue)
end

-- Notes `entry` in `profile` when it is new; returns whether it was.
local function note(profile: Profile.Profile, entry: Economy.PenEntry): boolean
	local obtained, isNew = CollectionRules.note(profile.collection, entry)
	if isNew then
		profile.collection = obtained
	end
	return isNew
end

-- Asks for a save that nothing waits for.
local function save(session: Session)
	if not ctx.Persistence.saveSoon(session) then
		Log.count(SCOPE, "save_failed")
	end
end

-- Notes what the pen of `session`, which has just become ready, holds and the collection lacks: a
-- beast in the pen was delivered, whatever became of its note. Those leave no reward to collect: it may
-- have been paid already. Then tells the client. It asks for no save: the pen gives those notes back on
-- every entry, a beast leaves it only with a save of the whole profile, and one asked for here would hold
-- back the player's next (decision D75).
local function open(session: Session)
	local profile = readyProfile(session)
	if profile == nil then
		return
	end
	-- Reason: saved data that ProfileRules.validate checked on load: known species and mutations.
	for _, entry in profile.beasts :: { any } do
		note(profile, entry)
	end
	publish(session, profile)
end

-- Notes the beast `beastId` that the player of `session` delivered, into the pen or sold at its door.
local function delivered(session: Session, beastId: string)
	local profile, beast = readyProfile(session), ctx.Beasts.get(beastId)
	if profile == nil or beast == nil then
		-- The pen notes it the next time the player enters, unless it was sold at the door.
		Log.count(SCOPE, "note_lost")
		return
	end
	Collection.add(session, { species = beast.species, mutation = beast.mutation })
end

-- Notes `entry`, a beast the player of `session` has just got, with its reward to collect, and saves and
-- tells of it only when it is new. Does nothing while the profile is not loaded.
function Collection.add(session: Session, entry: Economy.PenEntry)
	local profile = readyProfile(session)
	if profile == nil or not note(profile, entry) then
		return
	end
	-- In the same save as its note: neither is ever there without the other.
	profile.collectionDue = CollectionRules.note(profile.collectionDue, entry)
	publish(session, profile)
	save(session)
	noted:Fire(session, entry.species, CollectionRules.formOf(entry))
end

-- Pays the player of `session` the reward of `biome` and returns its coins. Refuses, and changes
-- nothing, when a species is missing, when it was collected already or when Wallet does not pay.
local function claim(session: Session, biome: string): Result.Result<number>
	local profile = readyProfile(session)
	if profile == nil then
		return Result.fail("not_ready")
	end
	local state, reward = CollectionRules.claimState(viewOf(profile), biome), Config.Rewards[biome]
	if state == "claimed" then
		return Result.fail("already_claimed")
	elseif state ~= "ready" or reward == nil then
		return Result.fail("incomplete")
	end
	-- From the check to the mark nothing yields: no second request sees the coins paid and the reward
	-- still there, and no save takes one without the other.
	local paid = ctx.Wallet.change(session, reward, "collection")
	if not paid.ok then
		return paid
	end
	profile.collectionClaimed[biome] = true
	publish(session, profile)
	save(session)
	return Result.ok(reward)
end

-- Pays the player of `session` what waits for `species`, all its forms at once, and returns its coins.
-- Refuses, and changes nothing, when it was never delivered, when nothing waits or when Wallet does not
-- pay.
function Collection.claimSpecies(session: Session, species: string): Result.Result<number>
	local profile = readyProfile(session)
	if profile == nil then
		return Result.fail("not_ready")
	end
	local coins = CollectionRules.dueCoins(profile.collectionDue, species)
	if coins <= 0 then
		local isHad = profile.collection[species] ~= nil
		return Result.fail(if isHad then "already_claimed" else "incomplete")
	end
	-- As in `claim`, from the check to the mark nothing yields.
	local paid = ctx.Wallet.change(session, coins, "collection")
	if not paid.ok then
		return paid
	end
	local left = table.clone(profile.collectionDue)
	left[species] = nil
	profile.collectionDue = left
	publish(session, profile)
	save(session)
	return Result.ok(coins)
end

-- Stores dependencies. Must not yield.
function Collection.init(context: ServerContext)
	ctx = context
end

-- Follows the deliveries and the sessions that become ready, the ones already ready included, and
-- answers the two claims.
function Collection.start()
	connections:Connect(ctx.Trip.BeastDelivered, delivered)
	connections:Connect(ctx.PlayerSession.SessionReady, open)
	for _, session in ctx.PlayerSession.all() do
		open(session)
	end
	ctx.NetRouter.handle("ClaimCollectionReward", function(session, args: Context.ActionArgs)
		return claim(session, args.biome)
	end)
	ctx.NetRouter.handle("ClaimSpeciesReward", function(session, args: Context.ActionArgs)
		return Collection.claimSpecies(session, args.species)
	end)
end

-- Whether the player of `session` has `speciesId` noted in any form; false without a profile.
function Collection.has(session: Session, speciesId: string): boolean
	local profile = session.profile
	return profile ~= nil and profile.collection[speciesId] ~= nil
end

-- Whether every species that is not Legendary is noted; false without a profile.
function Collection.isComplete(session: Session): boolean
	local profile = session.profile
	return profile ~= nil and CollectionRules.isComplete(profile.collection)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.CollectionService = Collection

return service
