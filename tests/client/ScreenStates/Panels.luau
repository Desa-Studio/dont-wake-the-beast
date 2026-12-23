--!strict
-- Panels: the states of the panels that Layouts checks. R001-T095 and R001-T122 fill it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(script.Parent.Steps)

type Harness = ClientHarness.Harness

-- A seed that only sends `values`.
local function sends(values: { [string]: unknown }): (harness: Harness) -> ()
	return function(harness: Harness)
		harness.ownPosition = Steps.home
		Steps.push(harness, values)
	end
end

-- The levels of the upgrades, with those of `changed`.
local function levels(changed: { [string]: number }): { [string]: number }
	local all = { Feeder = 0, SoftGrip = 0, Pen = 0, CalmKit = 0, Cage = 0, Suspension = 0 }
	for name, level in changed do
		all[name] = level
	end
	return all
end

local LEVELS = levels({ Feeder = 2, Pen = 1, CalmKit = 3 })
local MAXED = {}
-- Reason: Config/Upgrades is a record of the six upgrades; walked here to find the top level of each.
for name, upgrade in (Upgrades :: any) :: { [string]: Upgrades.UpgradeConfig } do
	MAXED[name] = upgrade.MaxLevel
end
local RICH = 3200000
-- The three sizes and the mutations, with the longest names.
local SIZES = {
	{ species = "meadow_common", mutation = "Crystal", size = "Small" },
	{ species = "swamp_rare", mutation = "Crystal", size = "Large" },
	{ species = "meadow_rare", mutation = "Golden", size = "Large" },
	{ species = "meadow_rare", mutation = "Shadow" },
	{ species = "meadow_common", size = "Small" },
	{ species = "meadow_common" },
}
-- A beast in the player's arms, as the trip sends it.
local CARRIED = { id = "b1", species = "meadow_common", value = 90, at = 1000, rate = 0 }

-- The devices that have More.
local PHONES = { "Phone", "Notch" }
table.freeze(PHONES)

local PANELS: { Steps.State } = {
	{ name = "Pen.Loading", seed = sends({ coins = 0 }), panel = "Pen", shows = { "Waiting" } },
	{
		name = "Pen.Empty",
		seed = sends({ pen = {}, penCapacity = 10, upgrades = levels({}) }),
		panel = "Pen",
		shows = { "EmptyPen", "GoButton" },
		hides = { "SellButton", "Waiting" },
	},
	{
		name = "Pen.Locked",
		seed = sends({ pen = Steps.pen(3), penCapacity = 10, upgrades = levels({}) }),
		panel = "Pen",
		shows = { "Beast3", "LockedSlot" },
		hides = { "EmptyPen" },
	},
	{
		name = "Pen.Full",
		seed = sends({ pen = Steps.pen(10), penCapacity = 10 }),
		panel = "Pen",
		shows = { "Beast1" },
	},
	{
		name = "Pen.Thirty",
		seed = sends({ pen = Steps.pen(30), penCapacity = 30, upgrades = levels({ Pen = 4 }) }),
		panel = "Pen",
		shows = { "Beast1" },
		hides = { "LockedSlot" },
	},
	{
		name = "Pen.Sizes",
		seed = sends({ pen = SIZES, penCapacity = 10 }),
		panel = "Pen",
		shows = { "Tag", "Stone" },
	},
	{
		name = "FullPen.Sizes",
		seed = sends({
			pen = SIZES,
			penCapacity = #SIZES,
			fullPen = { species = "meadow_common", mutation = "Crystal", size = "Large" },
		}),
		panel = "FullPen",
		shows = { "Tag", "NewTag", "Stone" },
	},
	{
		name = "FullPen.Waiting",
		seed = sends({
			pen = Steps.pen(10),
			penCapacity = 10,
			fullPen = { species = "meadow_rare", mutation = "Golden" },
		}),
		panel = "FullPen",
		shows = { "NewTag", "SellButton" },
	},
	{
		name = "Upgrades.Loading",
		seed = sends({ coins = 0 }),
		panel = "Upgrades",
		shows = { "Waiting" },
		hides = { "BuyButton" },
	},
	{
		name = "Upgrades.Fresh",
		seed = sends({ upgrades = levels({}), coins = 0 }),
		panel = "Upgrades",
		shows = { "FeederRow", "Note" },
	},
	{
		name = "Upgrades.Poor",
		seed = sends({ upgrades = LEVELS, coins = 200 }),
		panel = "Upgrades",
		shows = { "FeederRow", "Note" },
	},
	{
		name = "Upgrades.Rich",
		seed = sends(Steps.trip(0, { upgrades = LEVELS, coins = RICH })),
		panel = "Upgrades",
		shows = { "FeederRow", "BuyButton" },
	},
	{
		name = "Upgrades.Maxed",
		seed = sends(Steps.trip(0, { upgrades = MAXED, coins = RICH })),
		panel = "Upgrades",
		shows = { "FeederRow", "BuyButton" },
		hides = { "Note" },
	},
	{
		name = "Rebirth.Loading",
		seed = sends({ coins = 0 }),
		panel = "Rebirth",
		shows = { "Waiting" },
		hides = { "Lose", "Offer" },
	},
	{
		name = "Rebirth.Far",
		seed = sends({ speed = 1500, coins = 5000, rebirths = 0 }),
		panel = "Rebirth",
		shows = { "Lose", "Keep", "Note", "RebirthButton" },
	},
	{
		name = "Rebirth.NoCoins",
		seed = sends({ speed = 9000, coins = 12650, rebirths = 1 }),
		panel = "Rebirth",
		shows = { "Note", "RebirthButton", "CartReward" },
	},
	{
		name = "Rebirth.Carrying",
		seed = sends({ speed = 9000, coins = RICH, rebirths = 1, trip = { CARRIED } }),
		panel = "Rebirth",
		shows = { "Note", "RebirthButton" },
	},
	{
		name = "Rebirth.Ready",
		seed = sends({ speed = 10000, coins = RICH, rebirths = 1 }),
		panel = "Rebirth",
		shows = { "Lose", "Keep", "CartReward", "RebirthButton" },
	},
	{
		name = "Rebirth.Max",
		seed = sends({ speed = 0, coins = 0, rebirths = #Rebirth.Steps }),
		panel = "Rebirth",
		shows = { "Max", "RebirthButton" },
		hides = { "Lose", "Offer" },
	},
	{
		name = "Biomes.First",
		seed = sends({ coins = 12500, biomes = { "Meadow" } }),
		panel = "Biomes",
	},
	{
		name = "Biomes.Rich",
		seed = sends({ coins = RICH, biomes = { "Meadow", "Swamp" }, rebirths = 1 }),
		panel = "Biomes",
	},
	{ name = "Shop.Loading", seed = sends({ coins = 0 }), panel = "Shop" },
	{
		name = "Shop.Open",
		seed = sends({
			shop = {
				step = 1,
				passes = { "Vip" },
				forSale = { "SpeedX4", "CoinsSmall", "CoinsMedium", "CoinsLarge" },
				secondChances = 0,
			},
		}),
		panel = "Shop",
	},
	{ name = "More.Open", seed = sends({ coins = 0 }), panel = "More", on = PHONES },
	{
		name = "More.Marks",
		seed = function(harness: Harness)
			sends({ coins = 0 })(harness)
			local PanelButtons =
				require(StarterPlayer.StarterPlayerScripts.Client.UI.Hud.PanelButtons)
			PanelButtons.setMark("Index", true)
			PanelButtons.setMark("Settings", true)
		end,
		panel = "More",
		shows = { "Mark" },
		on = PHONES,
	},
}
table.freeze(PANELS)

return PANELS
