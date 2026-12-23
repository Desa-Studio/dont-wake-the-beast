--!strict
-- Tests for CollectionPanel when the collection takes long to come, with the wait made short.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local TEXTS = Copy.Collection

jest.mock(UI.ThemeCollection, function()
	local theme = table.clone(jest.requireActual(UI.ThemeCollection) :: any)
	theme.SlowSeconds = 0.2
	return theme
end)

it("says that loading takes long, and only until the collection comes", function()
	jest.resetModules()
	local harness = ClientHarness.new()
	local ctx = ClientHarness.boot(harness)
	local stage = Stage.mount()
	local screen = require(UI.Panels.CollectionPanel).build(stage, ctx)
	ctx.PanelControls.open("Index")
	task.wait()
	local early = Probe.shows(screen.instance, TEXTS.Loading)
	local late = Stage.waitFor(function()
		return Probe.shows(screen.instance, TEXTS.Slow)
	end)
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	listener({ values = { collection = { obtained = {}, claimed = {} } }, cleared = {} })
	local after = Probe.shows(screen.instance, TEXTS.Slow)
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)

	expect({ early = early, late = late, after = after }).toEqual({
		early = true,
		late = true,
		after = false,
	})
end)
