--!strict
-- Tests for Announcement: the banner of a Legendary that appeared (decision D81). BiomeControls is
-- a fake written against its interface, so the spec does not depend on how the state reaches it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Signal = require(ReplicatedStorage.Packages.Signal)
local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local LegendaryConfig = require(ReplicatedStorage.Shared.Config.Legendary)
local BiomeTypes = require(ReplicatedStorage.Shared.Types.Biome)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type LegendaryView = BiomeTypes.LegendaryView

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local SECONDS = LegendaryConfig.AnnounceSeconds
local DAWNMANE: LegendaryView = { species = "meadow_legendary", biome = "Meadow" }
local MONARCH: LegendaryView = { species = "swamp_legendary", biome = "Swamp" }

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle?
-- What the fake BiomeControls says is alive, and the signal of its changes.
local alive: LegendaryView?
local legendaryChanged: Packages.Signal<LegendaryView?>

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	local booted = ClientHarness.boot(harness)
	alive, legendaryChanged = nil, Signal.new()
	-- Reason: a copy of the real controller with the two members this screen reads replaced.
	local controls = table.clone(booted.BiomeControls) :: any
	controls.LegendaryChanged = legendaryChanged
	controls.legendary = function(): LegendaryView?
		return alive
	end
	local copy = table.clone(booted) :: any
	copy.BiomeControls = controls
	ctx = copy
	stage = Stage.mount()
	screen = nil
end)

afterEach(function()
	if screen then
		screen.destroy()
	end
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function build(): GuiObject
	local handle: ClientContext.ScreenHandle = require(UI.Hud.Announcement).build(stage, ctx)
	screen = handle
	return handle.instance :: GuiObject
end

local function tell(view: LegendaryView?)
	alive = view
	legendaryChanged:Fire(view)
end

-- What the banner says, or nil while it is hidden.
local function shown(root: GuiObject): string?
	local text = root:FindFirstChild("Text", true)
	assert(text and text:IsA("TextLabel"), "expected the text of the banner")
	return if root.Visible then text.Text else nil
end

local function hides(root: GuiObject): boolean
	return Stage.waitFor(function()
		return not root.Visible
	end)
end

describe("Announcement", function()
	it("announces a Legendary for 6 s", function()
		local root = build()
		expect(shown(root)).toBeNil()

		tell(DAWNMANE)
		expect(shown(root)).toBe("A Legendary Dawnmane appeared in Meadow!")
		ClientHarness.advance(harness, SECONDS - 0.1)
		task.wait()
		expect(shown(root)).toBe("A Legendary Dawnmane appeared in Meadow!")
		ClientHarness.advance(harness, 0.2)

		expect(hides(root)).toBe(true)
	end)

	it("gives a new Legendary its whole time over the one before", function()
		local root = build()
		tell(DAWNMANE)
		ClientHarness.advance(harness, SECONDS - 1)
		tell(MONARCH)
		ClientHarness.advance(harness, SECONDS - 1)

		expect(shown(root)).toBe("A Legendary Mire Monarch appeared in Swamp!")
		ClientHarness.advance(harness, 1.1)
		expect(hides(root)).toBe(true)
	end)
end)

describe("Announcement of what changes", function()
	it("leaves at once when somebody got it", function()
		local root = build()
		tell(DAWNMANE)
		tell(nil)

		expect(hides(root)).toBe(true)
	end)

	it("comes back when a new one appears while it leaves", function()
		local root = build()
		tell(DAWNMANE)
		tell(nil)
		tell(MONARCH)
		-- Longer than the exit takes.
		task.wait(require(UI.Theme).Motion.ToastOut.Time * 2)

		expect(shown(root)).toBe("A Legendary Mire Monarch appeared in Swamp!")
	end)

	it("announces the one that was alive before the screen was built", function()
		alive = MONARCH

		expect(shown(build())).toBe("A Legendary Mire Monarch appeared in Swamp!")
	end)
end)

describe("Announcement and the touch", function()
	it("takes no input, so the thumbs reach the world through it", function()
		local root = build()
		tell(DAWNMANE)

		expect(root.Active).toBe(false)
		for _, item in root:GetDescendants() do
			expect(item:IsA("GuiButton")).toBe(false)
			if item:IsA("GuiObject") then
				expect(item.Active).toBe(false)
			end
		end
	end)
end)
