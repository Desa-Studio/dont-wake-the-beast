--!strict
-- Tests for SettingsPanel when the saved settings take long to come, with the wait made short.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local SLOW = "Still loading. Hang tight!"

jest.mock(UI.Theme, function()
	local theme = table.clone(jest.requireActual(UI.Theme) :: any)
	theme.Panels = table.clone(theme.Panels)
	theme.Panels.Waiting = table.clone(theme.Panels.Waiting)
	theme.Panels.Waiting.SlowSeconds = 0.2
	return theme
end)

it("says that loading takes long, and only until the settings come", function()
	jest.resetModules()
	local harness = ClientHarness.new()
	local ctx = ClientHarness.boot(harness)
	local stage = Stage.mount()
	local screen = require(UI.Panels.SettingsPanel).build(stage, ctx)
	ctx.PanelControls.open("Settings")
	local early = Probe.shows(screen.instance, "Loading…")
	local late = Stage.waitFor(function()
		return Probe.shows(screen.instance, SLOW)
	end)
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	local settings = { sound = true, music = true, effects = "High", pajamas = true }
	listener({ values = { settings = settings }, cleared = {} })
	local after = Probe.shows(screen.instance, SLOW)
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)

	expect({ early = early, late = late, after = after }).toEqual({
		early = true,
		late = true,
		after = false,
	})
end)
