--!strict
-- Collection: the states of the collection panel that Layouts checks (R001-T094). The panel opens on the
-- first tab whose reward waits, or on the one the seed turns it to.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Legendary = require(ReplicatedStorage.Shared.Config.Legendary)
local CollectionRules = require(ReplicatedStorage.Shared.Rules.CollectionRules)
local Biome = require(ReplicatedStorage.Shared.Types.Biome)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(script.Parent.Steps)

type Harness = ClientHarness.Harness
type Counts = { [string]: number }
type Values = { [string]: unknown }

-- What the button of the reward says while it waits for the server.
local CLAIMING = Steps.text(Copy.Collection.Claiming)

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

-- A seed of a player who asks for the reward of Meadow, and `answer` is what the server says.
local function asks(answer: ClientHarness.Answer): (harness: Harness) -> ()
	return function(harness: Harness)
		has("Meadow", { Meadow = 4 }, {}, { "Meadow" })(harness)
		harness.answers.ClaimCollectionReward = answer
		local Controllers = StarterPlayer.StarterPlayerScripts.Client.Controllers
		require(Controllers.CollectionControls).claim("Meadow")
	end
end

-- A seed of a player with every Legendary beast, whose rates are the longest of the panel.
local function hasLegends(harness: Harness)
	local obtained = {}
	for _, species in Legendary.Species do
		obtained[species.id] = { Normal = true, Shadow = true }
	end
	has("Legendary", {}, {}, { "Meadow" })(harness)
	Steps.push(harness, { collection = { obtained = obtained, claimed = {} } })
end

local FIRST: { string } = { "Meadow" }
local EVERY: { string } = Biome.Names :: { any }
local ALL: Counts = { Meadow = 4, Swamp = 4, Canyon = 4, Frost = 4, Volcano = 4 }
-- A seed of a player with coins to collect in two species of `tab`, the most that fit in one sign.
local function owes(tab: string, first: string, second: string): (harness: Harness) -> ()
	return function(harness: Harness)
		has(tab, { [tab] = 4 }, {}, EVERY)(harness)
		Steps.push(harness, {
			collectionDue = {
				[first] = { Normal = true },
				[second] = { Normal = true, Golden = true, Crystal = true, Shadow = true },
			},
		})
	end
end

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
		name = "Index.Frost",
		seed = has("Frost", ALL, { "Meadow", "Swamp", "Canyon" }, EVERY),
		panel = "Index",
		shows = { "frost_epicCard", HAD, "RewardButton" },
		hides = { NEVER, "Claimed" },
	},
	{
		name = "Index.Volcano",
		seed = has("Volcano", { Volcano = 2 }, {}, EVERY),
		panel = "Index",
		shows = { "volcano_epicCard", HAD, NEVER, "Rate", "RewardButton" },
		hides = { "Claimed" },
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
	{
		name = "Index.Legends",
		seed = hasLegends,
		panel = "Index",
		shows = { "canyon_legendaryCard", HAD, "Rate" },
		hides = { NEVER, "RewardButton" },
	},
	{
		name = "Index.Finds",
		seed = owes("Meadow", "meadow_common", "meadow_rare"),
		panel = "Index",
		shows = { "Find", Steps.text("+60"), "RewardButton" },
	},
	{
		name = "Index.FindsVolcano",
		seed = owes("Volcano", "volcano_common", "volcano_epic"),
		panel = "Index",
		shows = { "Find", "RewardButton" },
	},
	{
		name = "Index.Claiming",
		seed = asks(function(): unknown
			-- The server never answers.
			return coroutine.yield()
		end),
		panel = "Index",
		shows = { "meadow_epicCard", "RewardButton", CLAIMING },
		hides = { "Claimed" },
	},
	{
		name = "Index.Refused",
		seed = asks(function(): unknown
			return Result.fail("not_ready")
		end),
		panel = "Index",
		shows = { "meadow_epicCard", "RewardButton", "Toast" },
		hides = { "Claimed", CLAIMING },
	},
}
table.freeze(COLLECTION)

return COLLECTION
