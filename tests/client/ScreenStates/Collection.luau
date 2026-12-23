--!strict
-- Collection: the states of the collection panel that Layouts checks (R001-T094). The panel opens on the
-- first tab whose reward waits, or on the one the seed turns it to.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local CollectionRules = require(ReplicatedStorage.Shared.Rules.CollectionRules)
local Biome = require(ReplicatedStorage.Shared.Types.Biome)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(script.Parent.Steps)

type Harness = ClientHarness.Harness
type Counts = { [string]: number }
type Values = { [string]: unknown }

-- A collection with the first species of each biome, as many as `counts` says, the first of them with
-- every mutation.
local function collectionOf(counts: Counts, claimed: { string }): Values
	local obtained, rewards = {}, {}
	for biome, count in counts do
		for index, species in CollectionRules.speciesOf(biome) do
			if index <= count then
				local all = { Normal = true, Golden = true, Crystal = true, Shadow = true }
				obtained[species.id] = if index == 1 then all else { Normal = true }
			end
		end
	end
	for _, biome in claimed do
		rewards[biome] = true
	end
	return { collection = { obtained = obtained, claimed = rewards } }
end

-- A seed that sends that collection to a player with `biomes` open, and turns the panel to `tab`.
local function has(
	tab: string,
	counts: Counts,
	claimed: { string },
	biomes: { string }
): (harness: Harness) -> ()
	return function(harness: Harness)
		harness.ownPosition = Steps.home
		local values = collectionOf(counts, claimed)
		values.biomes = biomes
		Steps.push(harness, values)
		local Panels = StarterPlayer.StarterPlayerScripts.Client.UI.Panels
		require(Panels.CollectionPanel).turnTo(tab)
	end
end

local FIRST: { string } = { "Meadow" }
local EVERY: { string } = Biome.Names :: { any }
local ALL: Counts = { Meadow = 4, Swamp = 4, Canyon = 4 }
-- What shows of a species the player has, and of one they never had.
local HAD, NEVER = "SpeciesName", "Unknown"
-- The gem of a mutation the player got, on a card: those of the legend are samples.
local GEM = "Stone"

local COLLECTION: { Steps.State } = {
	{
		name = "Index.Loading",
		seed = function() end,
		panel = "Index",
		shows = { "WaitingCard", "Caption", "Legend" },
		hides = { "RewardButton", "meadow_commonCard" },
	},
	{
		name = "Index.Empty",
		seed = has("Meadow", {}, {}, FIRST),
		panel = "Index",
		shows = { "meadow_commonCard", NEVER, "RewardButton", "Legend" },
		hides = { HAD, GEM, "WaitingCard" },
	},
	{
		name = "Index.Some",
		seed = has("Meadow", { Meadow = 2 }, {}, FIRST),
		panel = "Index",
		shows = { HAD, NEVER, "Rate", GEM, "RewardButton" },
		hides = { "Claimed" },
	},
	{
		name = "Index.Ready",
		seed = has("Canyon", ALL, { "Meadow", "Swamp" }, EVERY),
		panel = "Index",
		shows = { "canyon_epicCard", HAD, "RewardButton" },
		hides = { NEVER, "Claimed" },
	},
	{
		name = "Index.Claimed",
		seed = has("Swamp", { Meadow = 4, Swamp = 4 }, { "Meadow", "Swamp" }, EVERY),
		panel = "Index",
		shows = { "swamp_rareCard", HAD, "Claimed" },
		hides = { NEVER, "RewardButton" },
	},
	{
		name = "Index.Complete",
		seed = has("Canyon", ALL, EVERY, EVERY),
		panel = "Index",
		shows = { "canyon_commonCard", HAD, "Claimed" },
		hides = { NEVER, "RewardButton" },
	},
	{
		name = "Index.Locked",
		seed = has("Canyon", { Meadow = 1 }, {}, FIRST),
		panel = "Index",
		shows = { "canyon_commonCard", NEVER, "RewardButton" },
		hides = { HAD },
	},
	{
		name = "Index.Legendary",
		seed = has("Legendary", { Meadow = 1 }, {}, FIRST),
		panel = "Index",
		shows = { "canyon_legendaryCard", NEVER, "ProgressBar" },
		hides = { "RewardButton", "Claimed" },
	},
}
table.freeze(COLLECTION)

return COLLECTION
