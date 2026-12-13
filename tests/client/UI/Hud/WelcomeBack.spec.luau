--!strict
-- Tests for WelcomeBack: the notice of what the pen made while the player was away.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle
local shows: { { unknown } }

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	local Toast = require(UI.Primitives.Toast)
	local show = jest.spyOn(Toast, "show")
	shows = show.mock.calls
	screen = require(UI.Hud.WelcomeBack).build(stage, ctx)
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function pushState(values: { [string]: unknown })
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	listener({ values = values, cleared = {} })
end

describe("WelcomeBack", function()
	it("shows the coins made while away once", function()
		pushState({ offlineEarned = 7200 })
		-- A second value in the same session, as after a resend, shows nothing more.
		pushState({ offlineEarned = 120 })

		expect(shows).toEqual({
			{ "Welcome back! Your pen made 7,200 coins while you were away.", "good" },
		})
	end)

	it("shows nothing when nothing was made", function()
		pushState({ offlineEarned = 0 })

		expect(#shows).toBe(0)
	end)
end)
