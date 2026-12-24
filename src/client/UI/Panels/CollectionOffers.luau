--!strict
-- CollectionOffers: the tabs of the collection panel, the species of each one and what its footer says
-- for what the player has: what is missing, the reward that waits, the one collected or the biome that
-- is still closed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rewards = require(ReplicatedStorage.Shared.Config.Collection).Rewards
local TEXTS = require(ReplicatedStorage.Shared.Config.Copy).Collection
local Legendary = require(ReplicatedStorage.Shared.Config.Legendary)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local CollectionRules = require(ReplicatedStorage.Shared.Rules.CollectionRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Collection = require(ReplicatedStorage.Shared.Types.Collection)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local CollectionFooter = require(script.Parent.CollectionFooter)

type ClientContext = ClientContext.ClientContext
type Offer = CollectionFooter.Offer

-- The tab of the beasts no reward asks for; the others are the biomes of Config, by name and in the
-- order a player reaches them.
local LEGENDARY = "Legendary"
local BIOMES = WorldLayout.biomes()
table.freeze(BIOMES)
local TABS = table.clone(BIOMES)
table.insert(TABS, LEGENDARY)
table.freeze(TABS)

local CollectionOffers = {}

-- The tabs, in order.
CollectionOffers.tabs = TABS

-- The species of `tab`, from Common to the rarest.
function CollectionOffers.speciesOf(tab: string): { Beast.Species }
	return if tab == LEGENDARY then Legendary.Species else CollectionRules.speciesOf(tab)
end

-- Whether a species of `tab` has its own coins to collect.
local function hasFind(due: Collection.Obtained, tab: string): boolean
	for _, species in CollectionOffers.speciesOf(tab) do
		if due[species.id] then
			return true
		end
	end
	return false
end

-- The tabs with something to collect: the reward of the biome or that of a species.
function CollectionOffers.waitingTabs(ctx: ClientContext): { [string]: boolean }
	local view, due = ctx.CollectionControls.view(), ctx.CollectionControls.due()
	local waiting: { [string]: boolean } = {}
	for _, tab in TABS do
		if CollectionRules.claimState(view, tab) == "ready" or hasFind(due, tab) then
			waiting[tab] = true
		end
	end
	return waiting
end

-- The tab the panel opens on: the first biome whose reward waits, `last`, the one it closed on, if a
-- species of it does, the first one with such a species, or `last`.
function CollectionOffers.firstTab(ctx: ClientContext, last: string): string
	local view = ctx.CollectionControls.view()
	for _, biome in BIOMES do
		if CollectionRules.claimState(view, biome) == "ready" then
			return biome
		end
	end
	local waiting = CollectionOffers.waitingTabs(ctx)
	if not waiting[last] then
		for _, tab in TABS do
			if waiting[tab] then
				return tab
			end
		end
	end
	return last
end

-- The offer of a biome that has all its species, with its reward still there.
local function readyOffer(ctx: ClientContext, biome: string, total: number): Offer
	local waiting = ctx.CollectionControls.claiming()
	local coins = Format.short(Rewards[biome] or 0)
	return {
		caption = string.format(TEXTS.Ready, total),
		have = total,
		total = total,
		action = if waiting then "claiming" else "claim",
		text = if waiting == biome then TEXTS.Claiming else string.format(TEXTS.Claim, coins),
	}
end

-- The offer of a biome that misses species.
local function openOffer(ctx: ClientContext, biome: string, have: number, total: number): Offer
	if not ctx.BiomeControls.isOpen(biome) then
		return {
			caption = string.format(TEXTS.Locked, biome),
			have = have,
			total = total,
			action = "biomes",
			text = TEXTS.GoToBiomes,
		}
	end
	local goal = string.format(TEXTS.Goal, total, Format.short(Rewards[biome] or 0))
	return {
		caption = if have == 0 then TEXTS.Empty else goal,
		have = have,
		total = total,
		action = "catch",
		text = string.format(TEXTS.CatchMore, total - have),
	}
end

-- What the footer says in `tab`; `isSlow` once the collection takes long to come.
function CollectionOffers.of(ctx: ClientContext, tab: string, isSlow: boolean): Offer
	local controls = ctx.CollectionControls
	if not controls.isLoaded() then
		return { caption = if isSlow then TEXTS.Slow else TEXTS.Loading }
	end
	local view = controls.view()
	if tab == LEGENDARY then
		local have = 0
		for _, species in Legendary.Species do
			have += if view.obtained[species.id] then 1 else 0
		end
		return { caption = TEXTS.LegendaryNote, have = have, total = #Legendary.Species }
	end
	local have, total = CollectionRules.progress(view.obtained, tab)
	local state = CollectionRules.claimState(view, tab)
	if state == "claimed" then
		local isComplete = CollectionRules.isComplete(view.obtained)
		local caption = if isComplete then TEXTS.Complete else string.format(TEXTS.Done, total)
		return { caption = caption, have = have, total = total, claimed = true }
	elseif state == "ready" then
		return readyOffer(ctx, tab, total)
	end
	return openOffer(ctx, tab, have, total)
end

return CollectionOffers
