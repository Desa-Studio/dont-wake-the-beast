--!strict
-- Tests for ZoneName: the name of the biome the player walks into, with how hard it is.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local Theme = require(UI.Theme)

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle
local root: Frame

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	harness.ownPosition = Vector3.new(0, 3, 0)
	screen = require(UI.Hud.ZoneName).build(stage, ctx)
	root = screen.instance :: Frame
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- Puts the player well inside `biome`.
local function enter(biome: string)
	local gate = WorldLayout.gate(biome)
	local inside = if WorldLayout.biomeAt(gate.center.z + 60) == biome then 60 else -60
	harness.ownPosition = Vector3.new(0, 3, gate.center.z + inside)
	ClientHarness.advance(harness, Theme.Progress.CheckSeconds)
end

local function isGone(): boolean
	return Stage.waitFor(function()
		return not root.Visible
	end)
end

-- How many paws are lit.
local function lit(): number
	local count = 0
	for _, piece in root:GetDescendants() do
		if piece:IsA("ImageLabel") and piece.ImageColor3 == Theme.Hud.Zone.Lit then
			count += 1
		end
	end
	return count
end

describe("ZoneName", function()
	it("names the biome with a paw per step of difficulty, and leaves on its own", function()
		expect(root.Visible).toBe(false)
		enter("Swamp")
		expect(root.Visible).toBe(true)
		expect(Probe.shows(root, "Swamp")).toBe(true)
		expect(lit()).toBe(2)

		ClientHarness.advance(harness, Theme.Hud.Zone.Seconds)
		expect(isGone()).toBe(true)
		ClientHarness.advance(harness, 1)
		expect(root.Visible).toBe(false)
	end)

	it("says the next one", function()
		enter("Swamp")
		enter("Canyon")
		expect(Probe.shows(root, "Canyon")).toBe(true)
		expect(lit()).toBe(3)
	end)

	it("says nothing to who carries a beast", function()
		ShopSteps.carry(harness, 1)
		enter("Swamp")
		expect(root.Visible).toBe(false)
	end)

	it("gives its place to a toast", function()
		enter("Swamp")
		local Toast = require(UI.Primitives.Toast)
		local toasts = Toast.new(stage, {})
		Toast.show("Got it!", "good")
		expect(root.Visible).toBe(false)
		toasts.destroy()
	end)
end)
