--!strict
-- Tests for LoadingCover (T6 of spec 008): what covers the world until it is drawn, ten seconds at most.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local LOOK = require(UI.Theme).Cover

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle?
-- Whether the pieces of the map have come.
local isReady: boolean

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	screen = nil
	isReady = false
	jest.spyOn(ctx.MapPieceView, "isReady").mockImplementation(function(): boolean
		return isReady
	end)
end)

afterEach(function()
	if screen then
		screen.destroy()
	end
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function mount(): Frame
	local built = require(UI.Hud.LoadingCover).build(stage, ctx)
	screen = built
	return built.instance :: Frame
end

-- Lets `seconds` go by, a frame every tenth of a second.
local function wait(seconds: number)
	for _ = 1, math.ceil(seconds * 10) do
		ClientHarness.advance(harness, 0.1)
	end
end

describe("LoadingCover", function()
	it("covers the world until it is drawn, and goes up", function()
		local cover = mount()
		wait(3)
		expect(cover.Visible).toBe(true)
		expect(cover.Position).toEqual(UDim2.fromScale(0, 0))
		expect(Probe.shows(cover, "Shh…")).toBe(true)

		isReady = true
		-- The pieces stand a few in each frame.
		wait(LOOK.Settle / 2)
		expect(cover.Position).toEqual(UDim2.fromScale(0, 0))
		wait(LOOK.Settle + LOOK.Leave)
		expect(cover.Visible).toBe(false)
		-- Nothing of the drawing is kept for the rest of the session.
		expect(cover:FindFirstChild("Sleeper")).toBeNil()
	end)

	it("takes the touches meant for the buttons under it, and no focus", function()
		local shield = mount():FindFirstChildOfClass("TextButton")
		assert(shield, "expected a button under the drawing")
		expect(shield.Size).toEqual(UDim2.fromScale(1, 1))
		expect(shield.Selectable).toBe(false)
	end)

	it("stays while the player has no character to look at", function()
		harness.ownPosition = nil
		isReady = true
		local cover = mount()
		wait(3)
		expect(cover.Visible).toBe(true)
	end)

	it("never stays longer than its time", function()
		local cover = mount()
		wait(LOOK.Most + LOOK.Leave + 0.2)
		expect(cover.Visible).toBe(false)
	end)

	it("does not come up for a world that is there already", function()
		isReady = true
		expect(mount().Visible).toBe(false)
	end)
end)
