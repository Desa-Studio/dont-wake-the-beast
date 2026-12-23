--!strict
-- CollectionControls: what the collection panel reads and asks for: the species and mutations the
-- player delivered and the reward of each biome (decision D95). It reads the state key `collection`,
-- checks its shape, and turns a claim into a request (Infra/Requests). One claim waits at a time.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Rewards = require(ReplicatedStorage.Shared.Config.Collection).Rewards
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Requests = require(ReplicatedStorage.Shared.Infra.Requests)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Collection = require(ReplicatedStorage.Shared.Types.Collection)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type ClientContext = ClientContext.ClientContext

local SCOPE = "CollectionControls"
local KEY = "collection"
-- What the player has until the server says otherwise.
local EMPTY: Collection.CollectionView = table.freeze({
	obtained = table.freeze({}) :: Collection.Obtained,
	claimed = table.freeze({}) :: { [string]: boolean },
})

local changed: Packages.Signal<> = Signal.new()
local claimed: Packages.Signal<string, number> = Signal.new()
local refused: Packages.Signal<string> = Signal.new()

local CollectionControls = {}

CollectionControls.name = "CollectionControls"

-- Fires when the collection of the player changed, or the claim that waits.
CollectionControls.Changed = changed
-- Fires with the biome and the coins its reward paid, once for each biome.
CollectionControls.Claimed = claimed
-- Fires with the code of the server's refusal of a claim.
CollectionControls.Refused = refused

local ctx: ClientContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
local current: Collection.CollectionView? = nil
-- What the player asked for, by biome, and the biome of the last claim.
local requests: Requests.Requests
local asked: string? = nil
-- The biomes whose reward this client heard was paid.
local paid: { [string]: boolean } = {}

-- Reads a table of names and yes or no that crossed the wire, or returns nil when it is not one.
local function flagsOf(value: unknown): { [string]: boolean }?
	if type(value) ~= "table" then
		return nil
	end
	local flags: { [string]: boolean } = {}
	-- Reason: the value crossed the wire; each entry is checked before it is kept.
	for name, flag in value :: { [unknown]: unknown } do
		if type(name) ~= "string" or type(flag) ~= "boolean" then
			return nil
		end
		flags[name] = flag
	end
	return flags
end

-- Reads a collection that crossed the wire, or returns nil when it is not one.
local function viewOf(value: unknown): Collection.CollectionView?
	if type(value) ~= "table" then
		return nil
	end
	-- Reason: the value crossed the wire; each field is checked before it is kept.
	local fields = value :: { [string]: unknown }
	local rewards = flagsOf(fields.claimed)
	if rewards == nil or type(fields.obtained) ~= "table" then
		return nil
	end
	local obtained: Collection.Obtained = {}
	-- Reason: as above.
	for species, noted in fields.obtained :: { [unknown]: unknown } do
		local forms = flagsOf(noted)
		if type(species) ~= "string" or forms == nil then
			return nil
		end
		obtained[species] = forms
	end
	return table.freeze({ obtained = obtained, claimed = rewards })
end

local function onCollection(value: unknown)
	local view = viewOf(value)
	if value ~= nil and view == nil then
		Log.warn(SCOPE, "ignored a collection state that is not one")
		return
	end
	current = view
	changed:Fire()
end

-- Stores dependencies. Must not yield.
function CollectionControls.init(context: ClientContext)
	ctx = context
	requests = Requests.new(context, changed, refused)
end

-- Follows the state key `collection`, starting from what already arrived.
function CollectionControls.start()
	connections:Connect(ctx.ClientState.changed(KEY), onCollection)
	onCollection(ctx.ClientState.get(KEY))
end

-- Whether the server already sent the collection.
function CollectionControls.isLoaded(): boolean
	return current ~= nil
end

-- What the player delivered and the rewards they collected.
function CollectionControls.view(): Collection.CollectionView
	return current or EMPTY
end

-- The biome whose claim waits, or nil. The answer and the state that shows the reward collected come
-- apart, in any order: a paid claim waits for the state.
function CollectionControls.claiming(): string?
	local biome = asked
	if biome == nil or CollectionControls.view().claimed[biome] then
		return nil
	end
	return if paid[biome] or requests:isWaiting(biome) then biome else nil
end

-- What the server answered to a claim of `biome`. A reward that was paid is told also when the answer
-- comes late, and once: the player may have asked again meanwhile.
local function onAnswer(biome: string, result: Context.ActionResult, isLate: boolean)
	if result.ok then
		if not paid[biome] then
			paid[biome] = true
			local coins = result.value
			claimed:Fire(biome, if type(coins) == "number" then coins else Rewards[biome] or 0)
		end
	elseif not isLate and not CollectionControls.view().claimed[biome] then
		-- The state may have shown this one paid first.
		refused:Fire(result.code)
	end
end

-- Asks the server for the reward of `biome`, unless another claim still waits. A repeat is the same
-- request for the server, which pays once.
function CollectionControls.claim(biome: string)
	if CollectionControls.claiming() then
		return
	end
	asked = biome
	requests:ask(biome, {
		action = "ClaimCollectionReward",
		args = { biome = biome },
		about = biome,
		onAnswer = function(result: Context.ActionResult, isLate: boolean)
			onAnswer(biome, result, isLate)
		end,
	})
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.CollectionControlsController = CollectionControls

return controller
