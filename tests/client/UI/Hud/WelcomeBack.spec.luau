--!strict
-- Tests for WelcomeBack: the notice of what the pen made while the player was away.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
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
	-- What comes in one message is read before any of it is said.
	task.wait()
end

-- The server says that the player was away for `seconds` and their pen made `coins` meanwhile, the most it
-- makes alone or not.
local function cameBack(coins: number, seconds: number, isMost: boolean?)
	pushState({ absence = { coins = coins, seconds = seconds, isMost = isMost == true } })
end

describe("WelcomeBack", function()
	it("shows the coins made while away once", function()
		cameBack(1200, 1200)
		-- A second value in the same session, as after a resend, shows nothing more.
		cameBack(120, 1200)

		expect(shows).toEqual({
			{ "Welcome back! Your pen made 1,200 coins!", "good", false },
		})
	end)

	it("says the most the pen makes alone once it got there", function()
		cameBack(12400, 1800, true)

		expect(shows).toEqual({
			{ "Welcome back! Your pen made 12.4K coins! (max)", "good", false },
		})
	end)

	it("says nothing to who was gone for a moment, as with a connection that fell", function()
		cameBack(30, 30)

		expect(#shows).toBe(0)
	end)

	it("shows nothing when nothing was made", function()
		cameBack(0, 7200)

		expect(#shows).toBe(0)
	end)
end)

describe("WelcomeBack before every pass was read", function()
	-- The server says that the pen made `coins` in two hours, with passes still to read or not.
	local function hear(coins: number, isPartial: boolean?)
		pushState({
			absence = { coins = coins, seconds = 7200, isMost = true, isPartial = isPartial },
		})
	end

	it("waits for what the passes add, and says only that", function()
		hear(75000, true)
		ClientHarness.advance(harness, 1)
		expect(#shows).toBe(0)

		hear(150000)
		ClientHarness.advance(harness, 60)

		expect(shows).toEqual({
			{ "Welcome back! Your pen made 150K coins! (max)", "good", false },
		})
	end)

	it(
		"says what it knows after a few seconds without an answer, and not that it is all",
		function()
			hear(75000, true)
			ClientHarness.advance(harness, 10)
			expect(shows).toEqual({
				{ "Welcome back! Your pen made 75K coins!", "good", false },
			})

			hear(150000)
			ClientHarness.advance(harness, 60)
			expect(#shows).toBe(1)
		end
	)
end)

-- Puts the cover of the start over the stage, until it is destroyed.
local function coverUp(): any
	return require(ReplicatedFirst.First.FirstCover).show(stage, {
		clock = os.clock,
		frame = harness.frame,
		isStill = function()
			return true
		end,
		isLoaded = function()
			return false
		end,
		hasFont = function()
			return true
		end,
		tip = function()
			return ""
		end,
	})
end

describe("WelcomeBack under the cover", function()
	it("waits until the cover of the start is gone, which would hide it", function()
		local cover = coverUp()
		cameBack(1200, 1200)
		expect(#shows).toBe(0)

		cover.destroy()
		expect(#shows).toBe(1)
	end)

	it(
		"says what it knows once the cover is gone, not what it knew when it stopped waiting",
		function()
			local cover = coverUp()
			pushState({
				absence = { coins = 75000, seconds = 7200, isMost = true, isPartial = true },
			})
			ClientHarness.advance(harness, 10)
			pushState({ absence = { coins = 150000, seconds = 7200, isMost = true } })

			cover.destroy()

			expect(shows).toEqual({
				{ "Welcome back! Your pen made 150K coins! (max)", "good", false },
			})
		end
	)
end)

describe("WelcomeBack and who woke up", function()
	it("says first that the beast is bigger, and then the coins", function()
		pushState({
			absence = { coins = 1200, seconds = 1200, isMost = false },
			woke = { species = "meadow_common", size = "Large", number = 1 },
		})

		expect(shows).toEqual({
			{ "Meadow Snoozer is BIG! 1/s → 1.5/s", "good", true },
			{ "Welcome back! Your pen made 1,200 coins!", "good", false },
		})
	end)

	it("says it too of who wakes up while the player is here, once each", function()
		pushState({ woke = { species = "meadow_common", number = 1 } })
		pushState({ woke = { species = "meadow_common", number = 1 } })
		pushState({ woke = { species = "meadow_common", size = "Large", number = 2 } })

		expect(shows).toEqual({
			{ "Meadow Snoozer grew! 0.8/s → 1/s", "good", true },
			{ "Meadow Snoozer is BIG! 1/s → 1.5/s", "good", true },
		})
	end)
end)
