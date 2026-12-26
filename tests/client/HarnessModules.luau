--!strict
-- HarnessModules: every client module but App, in the order of Main, for ClientHarness to boot. A module
-- that Main gains goes here too.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)

local HarnessModules = {}

-- The first ones of Main: the state, what the player can do and the panels.
local function controls(): { Lifecycle.Module }
	local Client = StarterPlayer.StarterPlayerScripts.Client
	return {
		require(Client.Controllers.NetClient),
		require(Client.State.ClientState),
		require(Client.Controllers.Input),
		require(Client.Controllers.BeastView),
		require(Client.Controllers.Carry),
		require(Client.Controllers.TripControls),
		require(Client.Controllers.EconomyControls),
		require(Client.Controllers.ProgressControls),
		require(Client.Controllers.CartControls),
		require(Client.Controllers.BiomeControls),
		require(Client.Controllers.ShopControls),
		require(Client.Controllers.CollectionControls),
		require(Client.Controllers.CompanionControls),
		require(Client.Controllers.SettingsControls),
		require(Client.Controllers.GoalControls),
		require(Client.Controllers.WonderControls),
		require(Client.Controllers.NightControls),
		require(Client.Controllers.PeddlerControls),
		require(Client.Controllers.GiantControls),
		require(Client.Controllers.PanelControls),
	}
end

-- The ones after them: what is seen and heard.
local function views(): { Lifecycle.Module }
	local Client = StarterPlayer.StarterPlayerScripts.Client
	return {
		require(Client.Controllers.PenView),
		require(Client.Controllers.CompanionView),
		require(Client.Controllers.PajamasView),
		require(Client.Controllers.PlotView),
		require(Client.Controllers.BedView),
		require(Client.Controllers.TreadmillView),
		require(Client.Controllers.Poses),
		require(Client.Controllers.CartView),
		require(Client.Controllers.WildBeastView),
		require(Client.Controllers.NoiseView),
		require(Client.Controllers.GuardView),
		require(Client.Controllers.GateView),
		require(Client.Controllers.TutorialView),
		require(Client.Controllers.Stands),
		require(Client.Controllers.PeddlerView),
		require(Client.Controllers.BiomeView),
		require(Client.Controllers.MapPieceView),
		require(Client.Controllers.LandmarkView),
		require(Client.Controllers.AmbienceView),
		require(Client.Controllers.SceneryView),
		require(Client.Controllers.NightView),
		require(Client.Controllers.WeatherView),
		require(Client.Controllers.GiantView),
		require(Client.Controllers.Moments),
		require(Client.Controllers.GiftControls),
		require(Client.Controllers.Effects),
		require(Client.Controllers.Audio),
		require(Client.Controllers.ChatTags),
	}
end

-- Asked again for each harness: `jest.resetModules()` gives fresh ones.
function HarnessModules.all(): { Lifecycle.Module }
	local modules = controls()
	for _, module in views() do
		table.insert(modules, module)
	end
	return modules
end

return HarnessModules
