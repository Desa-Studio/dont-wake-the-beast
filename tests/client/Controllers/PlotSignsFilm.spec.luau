--!strict
-- Tests for the signs that BedView, PenView, PlotView and Stands float over a plot while a film of the HUD plays
-- over it (R012-BE): its name and its number are all there is to read then.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local PlotScene = require(ReplicatedStorage.Tests.client.Controllers.PlotView.PlotScene)
local PenHarness = require(ReplicatedStorage.Tests.client.PenHarness)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local LOOK = require(UI.Theme).Hud.Premiere
local EPIC = { species = "meadow_epic" }
-- Every sign of the player's plot: the bed, the coins, the next look and one over each stand.
local ALL = { "BedSign", "Floating", "Label", "NextLook" }

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local scene: ClientContext.ScreenHandle

-- The names of the signs that show over the plots now.
local function signs(): { string }
	local names: { string } = {}
	for _, gui in harness.viewRoot:QueryDescendants("BillboardGui") do
		assert(gui:IsA("BillboardGui"), "expected a sign")
		if gui.Enabled and not table.find(names, gui.Name) then
			table.insert(names, gui.Name)
		end
	end
	table.sort(names)
	return names
end

local function isPlaying(): boolean
	return (scene.instance :: Frame).Visible
end

-- Brings home one more Epic for a pen that holds `count` then: only the first has a film.
local function bring(count: number)
	local rate = { value = 0, at = PenHarness.Now, rate = 20 }
	Steps.push(
		harness,
		{ trip = { { id = "b1", value = 80, at = 1000, rate = 0, species = EPIC.species } } }
	)
	Steps.push(harness, {
		trip = {},
		pen = table.create(count, EPIC),
		uncollected = rate,
		collection = { obtained = { [EPIC.species] = { Normal = true } }, claimed = {} },
	})
	PlotScene.frames(harness, 0.3)
end

beforeEach(function()
	jest.resetModules()
	harness = PlotScene.new()
	stage = Stage.mount()
	harness.guiRoot = stage
	ctx = PlotScene.boot(harness)
	local hud = Instance.new("Frame")
	hud.Parent = stage
	scene = require(UI.Hud.DeliveryScene).build(stage, hud, ctx)
	PenHarness.cameraNear(harness, 1, 20)
	local own = PenHarness.plotWith(harness, 1, PenHarness.coins(PenHarness.Own, 0), {})
	own:SetAttribute("Rebirths", 0)
	Steps.push(harness, { plot = 1, pen = {}, trip = {} })
	Steps.push(harness, { uncollected = { value = 0, at = PenHarness.Now, rate = 0 } })
	Steps.push(harness, { collection = { obtained = {}, claimed = {} } })
	PlotScene.frames(harness, 0.5)
end)

afterEach(function()
	scene.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

describe("The signs of a plot under a film", function()
	it("keep quiet while a delivery has its film, and come back at its end", function()
		expect(signs()).toEqual(ALL)
		bring(1)
		expect(isPlaying()).toBe(true)
		expect(signs()).toEqual({})

		ClientHarness.advance(harness, LOOK.Seconds)
		PlotScene.frames(harness, 0.3)
		expect(isPlaying()).toBe(false)
		expect(signs()).toEqual(ALL)
	end)

	it("come back when it is cut", function()
		bring(1)
		expect(signs()).toEqual({})
		ctx.PanelControls.open("Pen")
		PlotScene.frames(harness, 0.3)
		expect(isPlaying()).toBe(false)
		expect(signs()).toEqual(ALL)
	end)

	it("stay for a delivery without a film", function()
		bring(1)
		ClientHarness.advance(harness, LOOK.Seconds)
		local partied = 0
		local connection = ctx.Moments.Partied:Connect(function()
			partied += 1
		end)
		bring(2)
		connection:Disconnect()
		expect(partied).toBe(1)
		expect(isPlaying()).toBe(false)
		expect(signs()).toEqual(ALL)
	end)
end)
