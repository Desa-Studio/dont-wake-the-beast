--!strict
-- Panels: the states of the panels of the pen, of the biomes and of More that Layouts checks.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local Result = require(ReplicatedStorage.Shared.Types.Result)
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

-- The same, with a server that refuses `action`, or that never answers it when there is no `code`.
local function sendsTo(
	action: string,
	code: string?,
	values: { [string]: unknown }
): (harness: Harness) -> ()
	return function(harness: Harness)
		harness.answers[action] = function(): unknown
			return if code then Result.fail(code) else coroutine.yield()
		end
		sends(values)(harness)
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
-- A pen with one in the Dream Bed: from 1000, when the clock of these screens starts, it sleeps 7 h 32 min.
local DREAMING: { { [string]: unknown } } = {
	{ species = "meadow_epic", mutation = "Golden", wakesAt = 1000 + 27120 },
	{ species = "meadow_common", size = "Small" },
	{ species = "meadow_rare", size = "Large" },
}
-- The three sizes and the mutations, with the longest names.
local SIZES = {
	{ species = "meadow_common", mutation = "Crystal", size = "Small" },
	{ species = "swamp_rare", mutation = "Crystal", size = "Large" },
	{ species = "meadow_rare", mutation = "Golden", size = "Large" },
	{ species = "meadow_rare", mutation = "Shadow" },
	{ species = "meadow_common", size = "Small" },
	{ species = "meadow_common" },
}
local SOLD = { pen = SIZES, penCapacity = 10 }
local ARRIVED = {
	pen = SIZES,
	penCapacity = #SIZES,
	fullPen = { species = "meadow_common", mutation = "Crystal", size = "Large" },
}
local READY = { speed = 10000, coins = RICH, rebirths = 1 }
-- A beast in the player's arms, as the trip sends it.
local CARRIED = { id = "b1", species = "meadow_common", value = 90, at = 1000, rate = 0 }

-- The devices that have More.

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
		shows = { "Beast3", "LockedButton" },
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
		hides = { "LockedButton" },
	},
	{
		name = "Pen.Sizes",
		seed = sends({ pen = SIZES, penCapacity = 10 }),
		panel = "Pen",
		shows = { "Tag", "Stone" },
	},
	{
		name = "Pen.Dreaming",
		seed = sends({ pen = DREAMING, penCapacity = 10 }),
		panel = "Pen",
		shows = { "Left", "WakeButton", "GrowButton", "FollowButton" },
	},
	{
		-- A first nap is asked for: the finger taps the button of the first that would grow.
		name = "Pen.ToBed",
		seed = sends({ pen = SIZES, penCapacity = 10, plot = 1, goals = 1 }),
		panel = "Pen",
		shows = { "TapFinger", "GrowButton", "SellButton" },
	},
	{
		name = "Pen.BedClosed",
		seed = sends({ pen = SIZES, penCapacity = 10, switchedOff = { Bed = true } }),
		panel = "Pen",
		shows = { "GrowButton", "FollowButton" },
	},
	{
		name = "Pen.WakeConfirm",
		seed = sends({ pen = DREAMING, penCapacity = 10 }),
		panel = "Pen",
		press = { "Beast1.WakeButton" },
		shows = { "Left", "WakeButton" },
	},
	{
		name = "Pen.Confirm",
		seed = sends(SOLD),
		panel = "Pen",
		press = { "Beast1.SellButton" },
		shows = { "SellButton" },
	},
	{
		name = "Pen.Selling",
		seed = sendsTo("SellBeast", nil, SOLD),
		panel = "Pen",
		press = { "Beast1.SellButton", "Beast1.SellButton" },
		shows = { "SellButton" },
		hides = { "Toast" },
	},
	{
		name = "Pen.Refused",
		seed = sendsTo("SellBeast", "no_such_beast", SOLD),
		panel = "Pen",
		press = { "Beast1.SellButton", "Beast1.SellButton" },
		shows = { "SellButton", "Toast" },
	},
	{
		name = "FullPen.Confirm",
		seed = sends(ARRIVED),
		panel = "FullPen",
		press = { "Choice0.SellButton" },
		shows = { "SellButton", "NewTag" },
	},
	{
		name = "FullPen.Selling",
		seed = sendsTo("ResolveFullPen", nil, ARRIVED),
		panel = "FullPen",
		press = { "Choice0.SellButton", "Choice0.SellButton" },
		shows = { "SellButton", "NewTag" },
	},
	{
		name = "FullPen.Sizes",
		seed = sends(ARRIVED),
		panel = "FullPen",
		shows = { "Tag", "NewTag", "Stone" },
	},
	{
		-- With the coins for more room, which goes first; and without them, after the beasts.
		name = "FullPen.Room",
		seed = sends({
			pen = Steps.pen(10),
			penCapacity = 10,
			coins = 2500,
			upgrades = levels({}),
			fullPen = { species = "meadow_epic" },
		}),
		panel = "FullPen",
		shows = { "PenCard", "BuyButton", "SellButton" },
	},
	{
		name = "FullPen.RoomMissing",
		seed = sends({
			pen = { { species = "meadow_rare" } },
			penCapacity = 1,
			coins = 20,
			upgrades = levels({}),
			fullPen = { species = "meadow_common" },
		}),
		panel = "FullPen",
		shows = { "PenCard", "BuyButton", "NewTag" },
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
		shows = { "FeederCard", "BuyButton" },
	},
	{
		name = "Upgrades.Poor",
		seed = sends({ upgrades = LEVELS, coins = 200 }),
		panel = "Upgrades",
		shows = { "FeederCard", "BuyButton" },
	},
	{
		name = "Upgrades.Rich",
		seed = sends(Steps.trip(0, { upgrades = LEVELS, coins = RICH })),
		panel = "Upgrades",
		shows = { "FeederCard", "BuyButton" },
	},
	{
		name = "Upgrades.Maxed",
		seed = sends(Steps.trip(0, { upgrades = MAXED, coins = RICH })),
		panel = "Upgrades",
		shows = { "FeederCard", '"MAX"' },
		hides = { "Padlock" },
	},
	{
		name = "Rebirth.Loading",
		seed = sends({ coins = 0 }),
		panel = "Rebirth",
		shows = { "Waiting" },
		hides = { "Lose", "Needs" },
	},
	{
		name = "Rebirth.Far",
		seed = sends({ speed = 1500, coins = 5000, rebirths = 0 }),
		panel = "Rebirth",
		shows = { "Lose", "Keep", "Needs", "RebirthButton", "PajamasReward" },
	},
	{
		name = "Rebirth.NoCoins",
		seed = sends({ speed = 9000, coins = 12650, rebirths = 1 }),
		panel = "Rebirth",
		shows = { "Needs", "RebirthButton", "CartReward" },
	},
	{
		name = "Rebirth.Carrying",
		seed = sends({ speed = 9000, coins = RICH, rebirths = 1, trip = { CARRIED } }),
		panel = "Rebirth",
		shows = { "Note", "RebirthButton" },
	},
	{
		name = "Rebirth.Ready",
		seed = sends(READY),
		panel = "Rebirth",
		shows = { "Lose", "Keep", "CartReward", "RebirthButton" },
	},
	{
		name = "Rebirth.Confirm",
		seed = sends(READY),
		panel = "Rebirth",
		press = { "RebirthButton" },
		shows = { "Lose", "Keep", "Note", "RebirthButton" },
		hides = { "Needs" },
	},
	{
		-- With the coins that nearly open the biome of the longest price.
		name = "Rebirth.ConfirmBiome",
		seed = sends({
			goals = 13,
			rebirths = 4,
			speed = 1000000,
			coins = 4600000,
			biomes = { "Meadow", "Swamp", "Canyon" },
		}),
		panel = "Rebirth",
		press = { "RebirthButton" },
		shows = { "Lose", "Keep", "Tip", "Note", "RebirthButton" },
		hides = { "Needs" },
	},
	{
		name = "Rebirth.Waiting",
		seed = sendsTo("Rebirth", nil, READY),
		panel = "Rebirth",
		press = { "RebirthButton", "RebirthButton" },
		shows = { "Needs", "RebirthButton" },
	},
	{
		name = "Rebirth.Last",
		seed = sends({ speed = 1249999, coins = RICH, rebirths = 9 }),
		panel = "Rebirth",
		shows = { "SpeedBar", "RebirthButton" },
	},
	{
		name = "Rebirth.Max",
		seed = sends({ speed = 0, coins = 0, rebirths = #Rebirth.Steps }),
		panel = "Rebirth",
		shows = { "Max", "RebirthButton" },
		hides = { "Lose", "Needs" },
	},
	{
		name = "Biomes.Loading",
		seed = sends({ coins = 0 }),
		panel = "Biomes",
		shows = { "Waiting" },
		hides = { "Hero" },
	},
	{
		name = "Biomes.First",
		seed = sends({ coins = 12500, biomes = { "Meadow" } }),
		panel = "Biomes",
		shows = { "Hero", "SwampTile", "UnlockButton", "Price" },
	},
	{
		name = "Biomes.Rich",
		seed = sends({ coins = RICH, biomes = { "Meadow", "Swamp" }, rebirths = 1 }),
		panel = "Biomes",
		shows = { "Hero", "CanyonTile", "UnlockButton", "Price" },
	},
	{
		name = "Biomes.Last",
		seed = sends({ coins = 12500, biomes = { "Meadow", "Swamp", "Canyon", "Frost" } }),
		panel = "Biomes",
		shows = { "Hero", "VolcanoTile", "UnlockButton", "Price" },
	},
	{
		name = "Biomes.Needs",
		seed = sends({ coins = 12500, biomes = { "Meadow" } }),
		panel = "Biomes",
		press = { "CanyonTile", "UnlockButton" },
		shows = { '"Needs Swamp"', "Toast" },
	},
	{
		name = "Biomes.All",
		seed = sends({ coins = RICH, biomes = { "Meadow", "Swamp", "Canyon", "Frost", "Volcano" } }),
		panel = "Biomes",
		shows = { "MeadowTile", "OpenLabel" },
		hides = { "UnlockButton" },
	},
	{
		name = "More.Open",
		seed = sends({ coins = 0 }),
		panel = "More",
		shows = {
			"OpenPen",
			"OpenUpgrades",
			"OpenRebirth",
			"OpenBiomes",
			"OpenCodes",
			"OpenSettings",
			"ShopTile",
			"OpenIndex",
		},
		hides = { "Mark" },
	},
	{
		name = "More.Marks",
		seed = function(harness: Harness)
			sends({ coins = 0 })(harness)
			local PanelButtons =
				require(StarterPlayer.StarterPlayerScripts.Client.UI.Hud.PanelButtons)
			PanelButtons.setMark("Pen", true)
			PanelButtons.setMark("Settings", true)
		end,
		panel = "More",
		shows = { "Mark" },
	},
}
table.freeze(PANELS)

return PANELS
