--!strict
-- Tests for Danger on the trips the tutorial guides (spec 013): the beast that cannot wake up asks for no Calm.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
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
local CALM = "Stop! Press Calm!"
-- What a beast loses each second, and a place right before the potholes on the way home.
local DRAIN = 2.4
local rows = SpawnRules.potholeRows("Meadow")
local BEFORE = Vector3.new(0, 3, rows[#rows] - 3)

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local edge: ClientContext.ScreenHandle
local order: ClientContext.ScreenHandle

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	edge = require(UI.Hud.DangerEdge).build(stage, ctx)
	order = require(UI.Hud.DangerOrder).build(stage, ctx)
end)

afterEach(function()
	edge.destroy()
	order.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

type Load = { species: string, value: number, isKept: boolean? }

-- Has the player, in `step` of the tutorial, carry `loads`: what each bar holds, and whether the server keeps that
-- beast asleep.
local function hold(step: { step: number, goal: string }, loads: { Load })
	harness.ownPosition = BEFORE
	local trip = {}
	for index, load in loads do
		table.insert(trip, {
			id = `b{index}`,
			species = load.species,
			value = load.value,
			at = harness.clock:now(),
			rate = DRAIN,
			isKept = load.isKept,
		})
	end
	ShopSteps.pushRaw(harness, { tutorial = step, trip = trip, calmCharges = 1, plot = 1 })
	ClientHarness.advance(harness, 0)
end

local function saysCalm(): boolean
	return (order.instance :: Frame).Visible and Probe.shows(order.instance, CALM)
end

local function isRed(): boolean
	return (edge.instance :: Frame).Visible
end

describe("Danger on the guided trips", function()
	it("says nothing of the beast that cannot wake up, however little is left", function()
		local guided: { [string]: { step: number, goal: string } } = {
			meadow_common = { step = 2, goal = "deliver" },
			meadow_uncommon = { step = 4, goal = "deliver" },
			meadow_rare = { step = 6, goal = "bring" },
		}
		for species, step in guided do
			for _, value in { 35, 15, 10 } do
				hold(step, { { species = species, value = value, isKept = true } })
				expect({ species, value, saysCalm(), isRed() }).toEqual({
					species,
					value,
					false,
					false,
				})
			end
		end
	end)

	it("speaks of the golden one, which can, and of any other beast", function()
		hold({ step = 7, goal = "bring" }, { { species = "meadow_rare", value = 10 } })
		expect(saysCalm()).toBe(true)
		hold({ step = 4, goal = "deliver" }, { { species = "meadow_epic", value = 10 } })
		expect(saysCalm()).toBe(true)
	end)

	it(
		"speaks of a second one of the same species, which can, though the kept one is lower",
		function()
			local step = { step = 6, goal = "bring" }
			local kept: Load = { species = "meadow_rare", value = 15, isKept = true }
			hold(step, { kept, { species = "meadow_rare", value = 90 } })
			expect({ saysCalm(), isRed() }).toEqual({ false, false })
			hold(step, { kept, { species = "meadow_rare", value = 18 } })
			expect(saysCalm()).toBe(true)
			hold(step, { kept, { species = "meadow_rare", value = 10 } })
			expect({ saysCalm(), isRed() }).toEqual({ true, true })
		end
	)
end)
