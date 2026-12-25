--!strict
-- Tests for LoadingCover (T6 of spec 008, H of spec 009): when the cover that was there before the client goes up.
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

local First = ReplicatedFirst.First
local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local LOOK = require(First.CoverLook).Cover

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
	require(First.FirstCover).show(stage, {
		clock = function()
			return harness.clock:now()
		end,
		frame = harness.frame,
		isStill = function()
			return false
		end,
		isLoaded = function()
			return true
		end,
		hasFont = function()
			return true
		end,
		tip = function()
			return "Walk, don't run!"
		end,
	})
end)

afterEach(function()
	if screen then
		screen.destroy()
	end
	local cover = require(First.FirstCover).current()
	if cover then
		cover.destroy()
	end
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function mount()
	screen = require(UI.Hud.LoadingCover).build(stage, ctx)
end

-- Lets `seconds` go by, a frame every tenth of a second.
local function wait(seconds: number)
	for _ = 1, math.ceil(seconds * 10) do
		ClientHarness.advance(harness, 0.1)
	end
end

local function isUp(): boolean
	return stage:FindFirstChild("FirstCover") ~= nil
end

describe("LoadingCover", function()
	it("keeps the cover until the world is drawn, and has it go up", function()
		mount()
		wait(3)
		expect(isUp()).toBe(true)

		isReady = true
		-- The pieces stand a few in each frame.
		wait(LOOK.Settle / 2)
		local cover = assert(require(First.FirstCover).current(), "expected the cover")
		expect(cover.instance.Position).toEqual(UDim2.fromScale(0, 0))
		wait(LOOK.Settle + LOOK.Leave)
		expect(isUp()).toBe(false)
	end)

	it("puts no second drawing over the first", function()
		mount()
		local beasts = 0
		for _, piece in stage:GetDescendants() do
			beasts += if piece.Name == "Beast" then 1 else 0
		end
		expect(beasts).toBe(1)
	end)

	it("keeps it while the player has no character to look at", function()
		harness.ownPosition = nil
		isReady = true
		mount()
		wait(3)
		expect(isUp()).toBe(true)
	end)
end)

describe("LoadingCover without a world", function()
	it("never keeps it longer than its time, nor waits for the map after that", function()
		-- The one of the cover itself is among them.
		local before = #harness.frame:GetConnections()
		mount()
		expect(#harness.frame:GetConnections()).toBe(before + 1)
		wait(LOOK.Most + LOOK.Leave + 0.2)
		expect(isUp()).toBe(false)
		expect(#harness.frame:GetConnections()).toBe(before - 1)
	end)

	it("does without one that left before the client came", function()
		local cover = assert(require(First.FirstCover).current(), "expected the cover")
		cover.destroy()
		mount()
		isReady = true
		wait(2)
		expect(isUp()).toBe(false)
	end)
end)
