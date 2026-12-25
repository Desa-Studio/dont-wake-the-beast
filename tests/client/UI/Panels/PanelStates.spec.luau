--!strict
-- Tests for PanelStates: what a panel says while the state of the player does not come.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local SLOW_SECONDS = 0.2
-- The gray cards of a panel that waits.
local WAITING = table.freeze({ Count = 4, Size = Vector2.new(140, 200) })

-- The wait of the game is 10 s: here it is short.
jest.mock(UI.Theme, function()
	local theme = table.clone(jest.requireActual(UI.Theme) :: any)
	theme.Panels = table.clone(theme.Panels)
	theme.Panels.Waiting = table.clone(theme.Panels.Waiting)
	theme.Panels.Waiting.SlowSeconds = SLOW_SECONDS
	return theme
end)

describe("PanelStates.waiting", function()
	it("cheers a player who waits for long, until the state comes", function()
		local PanelStates = require(UI.Panels.PanelStates)
		local stage, trove = Stage.mount(), Trove.new()
		local body, content = Instance.new("Frame"), Instance.new("Frame")
		body.Parent, content.Parent = stage, body
		local setLoaded = PanelStates.waiting(body, content, WAITING, trove)

		setLoaded(false)
		expect(Probe.texts(body)).toEqual({ "Loading…" })
		Stage.waitFor(function(): boolean
			return Probe.texts(body)[1] ~= "Loading…"
		end)
		expect(Probe.texts(body)).toEqual({ "Still loading. Hang tight!" })
		setLoaded(true)
		expect(Probe.texts(body)).toEqual({})
		expect(content.Visible).toBe(true)

		trove:Destroy()
		stage:Destroy()
	end)
end)
