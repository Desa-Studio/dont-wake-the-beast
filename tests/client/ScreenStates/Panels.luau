--!strict
-- Panels: the states of the panels that Layouts checks. R001-T095 and R001-T122 fill it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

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

local LEVELS = { Feeder = 2, SoftGrip = 0, Pen = 1, CalmKit = 5, Cage = 0, Suspension = 0 }
local RICH = 3200000
-- The three sizes, with the longest names.
local SIZES = {
	{ species = "meadow_common", mutation = "Crystal", size = "Small" },
	{ species = "swamp_rare", mutation = "Crystal", size = "Large" },
	{ species = "meadow_rare", mutation = "Golden", size = "Large" },
	{ species = "meadow_rare" },
	{ species = "meadow_common", size = "Small" },
}
-- The devices that have More.
local PHONES = { "Phone", "Notch" }
table.freeze(PHONES)

local PANELS: { Steps.State } = {
	{ name = "Pen.Empty", seed = sends({ pen = {}, penCapacity = 10 }), panel = "Pen" },
	{ name = "Pen.Full", seed = sends({ pen = Steps.pen(10), penCapacity = 10 }), panel = "Pen" },
	{
		name = "Pen.Sizes",
		seed = sends({ pen = SIZES, penCapacity = 10 }),
		panel = "Pen",
		shows = { "Tag" },
	},
	{
		name = "FullPen.Sizes",
		seed = sends({
			pen = SIZES,
			penCapacity = #SIZES,
			fullPen = { species = "meadow_common", mutation = "Crystal", size = "Large" },
		}),
		panel = "FullPen",
		shows = { "Tag", "NewTag" },
	},
	{
		name = "FullPen.Waiting",
		seed = sends({
			pen = Steps.pen(10),
			penCapacity = 10,
			fullPen = { species = "meadow_rare", mutation = "Golden" },
		}),
		panel = "FullPen",
	},
	{
		name = "Upgrades.Poor",
		seed = sends({ upgrades = LEVELS, coins = 200 }),
		panel = "Upgrades",
	},
	{
		name = "Upgrades.Rich",
		seed = sends(Steps.trip(0, { upgrades = LEVELS, coins = RICH })),
		panel = "Upgrades",
	},
	{
		name = "Rebirth.Far",
		seed = sends({ speed = 1500, coins = 5000, rebirths = 0 }),
		panel = "Rebirth",
	},
	{
		name = "Rebirth.Ready",
		seed = sends({ speed = 10000, coins = RICH, rebirths = 1 }),
		panel = "Rebirth",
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
