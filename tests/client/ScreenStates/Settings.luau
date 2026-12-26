--!strict
-- Settings: the states of the settings panel that Layouts checks.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Effects = require(ReplicatedStorage.Shared.Config.Effects)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(script.Parent.Steps)

-- What the panel shows in every state.
local CONTROLS = {
	"SoundSwitch",
	"MusicSwitch",
	"VibrationSwitch",
	"AutoButton",
	"HighButton",
	"LowButton",
	"Hint",
}

-- What only an Auto that means Low says.
local PICKED_LOW = Steps.text(Copy.Settings.AutoLow)

-- A seed of a player with those settings saved and that many rebirths, none when absent.
local function saved(
	sound: boolean,
	music: boolean,
	effects: string,
	rebirths: number?
): (harness: ClientHarness.Harness) -> ()
	return function(harness: ClientHarness.Harness)
		harness.ownPosition = Steps.home
		-- Who wants no sound wants no vibration: a state shows every switch off.
		local settings = {
			sound = sound,
			music = music,
			effects = effects,
			pajamas = true,
			vibration = sound,
		}
		Steps.push(harness, { plot = 1, coins = 0, settings = settings, rebirths = rebirths or 0 })
	end
end

-- The device of the player draws each frame in `frame` seconds, for `seconds` once the game is loaded.
local function runs(harness: ClientHarness.Harness, frame: number, seconds: number)
	for _ = 1, (Effects.WarmupSeconds + seconds) / frame + 2 do
		harness.frame:Fire(frame)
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
		seed = function(harness: ClientHarness.Harness)
			saved(true, true, "Auto")(harness)
			-- The states are mounted on a phone, which starts in Low and goes up if it runs well.
			runs(harness, 1 / 60, Effects.FastSeconds)
		end,
		panel = "Settings",
		shows = with({ "On", "ChosenCheck" }),
		hides = { "Off", PICKED_LOW },
	},
	{
		name = "Settings.AutoLow",
		seed = function(harness: ClientHarness.Harness)
			saved(true, true, "Auto")(harness)
			runs(harness, 0.2, Effects.SlowSeconds)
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
	{
		name = "Settings.Locked",
		seed = saved(true, true, "Low"),
		panel = "Settings",
		shows = with({ "PajamasLock" }),
		hides = { "PajamasSwitch" },
	},
	{
		name = "Settings.Pajamas",
		seed = saved(true, true, "Low", 1),
		panel = "Settings",
		shows = with({ "PajamasSwitch" }),
		hides = { "PajamasLock" },
	},
}
table.freeze(SETTINGS)

return SETTINGS
