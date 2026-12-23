--!strict
-- Settings: the states of the settings panel that Layouts checks.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Effects = require(ReplicatedStorage.Shared.Config.Effects)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(script.Parent.Steps)

-- What the panel shows in every state.
local CONTROLS = { "SoundSwitch", "MusicSwitch", "AutoButton", "HighButton", "LowButton", "Hint" }

-- What only an Auto that went down by itself says.
local PICKED_LOW = Steps.text(Copy.Settings.AutoLow)

-- A seed of a player with those settings saved.
local function saved(
	sound: boolean,
	music: boolean,
	effects: string
): (harness: ClientHarness.Harness) -> ()
	return function(harness: ClientHarness.Harness)
		harness.ownPosition = Steps.home
		local settings = { sound = sound, music = music, effects = effects }
		Steps.push(harness, { plot = 1, coins = 0, settings = settings })
	end
end

-- The pieces of CONTROLS and `more`.
local function with(more: { string }): { string }
	return table.move(more, 1, #more, #CONTROLS + 1, table.clone(CONTROLS))
end

local SETTINGS: { Steps.State } = {
	{
		name = "Settings.Loading",
		seed = function(harness: ClientHarness.Harness)
			harness.ownPosition = Steps.home
		end,
		panel = "Settings",
		shows = CONTROLS,
	},
	{
		name = "Settings.Auto",
		seed = saved(true, true, "Auto"),
		panel = "Settings",
		shows = with({ "On", "ChosenCheck" }),
		hides = { "Off", PICKED_LOW },
	},
	{
		name = "Settings.AutoLow",
		seed = function(harness: ClientHarness.Harness)
			saved(true, true, "Auto")(harness)
			-- Slow frames for as long as Auto takes to drop.
			local frame = 0.2
			for _ = 1, (Effects.WarmupSeconds + Effects.SlowSeconds) / frame + 2 do
				harness.frame:Fire(frame)
			end
		end,
		panel = "Settings",
		shows = with({ "On", "ChosenCheck", PICKED_LOW }),
	},
	{
		name = "Settings.Low",
		seed = saved(true, true, "Low"),
		panel = "Settings",
		shows = with({ "On", "ChosenCheck" }),
		hides = { PICKED_LOW },
	},
	{
		name = "Settings.Muted",
		seed = saved(false, false, "High"),
		panel = "Settings",
		shows = with({ "Off", "ChosenCheck" }),
		hides = { "On" },
	},
}
table.freeze(SETTINGS)

return SETTINGS
