--!strict
-- Tests for DeliveryScene and DeliveryTag (J3-T2 of spec 007): how much of a party each delivery is.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Beast = { species: string, mutation: string?, size: string? }

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local THEME = require(UI.Theme)
local LOOK, GAIN = THEME.Hud.Premiere, THEME.Guide.Gain

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local hud: Frame
local built: { ClientContext.ScreenHandle }
local scene: Frame
-- Whether the camera lets itself be moved, and whether a film has it.
local obeys: boolean
local isFilmed: boolean
local pen: { Beast }
local obtained: { [string]: { [string]: boolean } }

local function push(values: { [string]: unknown })
	Steps.push(harness, values)
end

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	stage = Stage.mount()
	harness.guiRoot = stage
	ctx = ClientHarness.boot(harness)
	obeys, isFilmed = true, false
	-- Reason: the context is read only for the game; a test gives it a camera.
	local open = ctx :: any
	open.deps.film = function(at: CFrame?): boolean
		if at and not obeys then
			return false
		end
		isFilmed = at ~= nil
		return true
	end
	hud = Instance.new("Frame")
	hud.Size = UDim2.fromScale(1, 1)
	hud.Parent = stage
	built = {
		require(UI.World.DeliveryTag).build(hud, ctx),
		require(UI.Hud.DeliveryScene).build(stage, hud, ctx),
	}
	scene = built[2].instance :: Frame
	pen, obtained = {}, {}
	harness.ownPosition = Steps.home
	push({ plot = 1, pen = {}, trip = {}, uncollected = { value = 0, at = 1000, rate = 0 } })
	push({ collection = { obtained = {}, claimed = {} } })
end)

-- From here on the player brought another one home long ago.
local function hadOne()
	obtained = { frost_common = { Normal = true } }
	push({ collection = { obtained = table.clone(obtained), claimed = {} } })
end

afterEach(function()
	for _, screen in built do
		screen.destroy()
	end
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- Brings `beasts` home, whose pen makes `rate` coins per second then.
local function bring(beasts: { Beast }, rate: number)
	local cargo = {}
	for index, beast in beasts do
		local bar = { id = `b{index}`, species = beast.species, value = 80, at = 1000, rate = 0 }
		table.insert(cargo, bar)
		table.insert(pen, beast)
		local forms = table.clone(obtained[beast.species] or {})
		forms[beast.mutation or "Normal"] = true
		obtained[beast.species] = forms
	end
	push({ trip = cargo })
	push({
		trip = {},
		pen = table.clone(pen),
		uncollected = { value = 0, at = 1000, rate = rate },
		collection = { obtained = table.clone(obtained), claimed = {} },
	})
	ClientHarness.advance(harness, 0)
end

-- What the tag over the pen says, or nothing while it does not show.
local function tag(): { string }
	local gui = stage:FindFirstChild("DeliveryTag")
	local label = gui and gui:FindFirstChildOfClass("BillboardGui")
	return if label and label.Enabled then Probe.texts(label) else {}
end

local function reveal()
	ClientHarness.advance(harness, LOOK.Reveal + 0.01)
	ClientHarness.advance(harness, LOOK.Count + 0.01)
end

describe("DeliveryTag", function()
	beforeEach(hadOne)

	it("says what any beast adds for about a second", function()
		bring({ { species = "meadow_uncommon" } }, 3)
		expect(table.find(tag(), "+3/s")).never.toBeNil()
		expect(table.find(tag(), "Dandy Dozer")).toBeNil()
		expect(scene.Visible).toBe(false)
		ClientHarness.advance(harness, GAIN.Seconds + 0.01)
		expect(tag()).toEqual({})
	end)

	it("names a Rare one, and says what a whole cart adds", function()
		bring({ { species = "meadow_rare" }, { species = "meadow_uncommon" } }, 11)
		ClientHarness.advance(harness, GAIN.Count + 0.01)
		expect(table.find(tag(), "+11/s")).never.toBeNil()
		expect(table.find(tag(), "Snorehorn")).never.toBeNil()
	end)

	it(
		"says what a new species paid, for longer, and nothing of what waits in the collection",
		function()
			push({ collectionDue = {} })
			bring({ { species = "meadow_uncommon" } }, 3)
			expect(table.find(tag(), "New! +180 coins")).never.toBeNil()
			ClientHarness.advance(harness, GAIN.Seconds + 0.01)
			expect(#tag() > 0).toBe(true)
			ClientHarness.advance(harness, GAIN.Rich)

			push({ collectionDue = { frost_uncommon = { Normal = true } } })
			bring({ { species = "frost_uncommon" } }, 9)
			expect(#tag() > 0).toBe(true)
			expect(string.find(table.concat(tag(), " "), "New!")).toBeNil()
		end
	)

	it("is silent while the film of a premiere tells it", function()
		bring({ { species = "meadow_epic" } }, 20)
		expect(tag()).toEqual({})
	end)
end)

describe("DeliveryScene for the first beast of a player", function()
	it("plays for a Common one, also in the tutorial, and gives the step back", function()
		push({ tutorial = { step = 2, goal = "deliver" } })
		bring({ { species = "meadow_common" } }, 1)
		push({ tutorial = { step = 3, goal = "collect" } })
		expect(scene.Visible and isFilmed and not hud.Visible).toBe(true)

		reveal()
		expect(Probe.shows(scene, "Meadow Snoozer")).toBe(true)
		expect(Probe.shows(scene, "+1/s")).toBe(true)
		-- No longer than any other film: the next step waits under it.
		ClientHarness.advance(harness, LOOK.Seconds - LOOK.Reveal - LOOK.Count)
		expect(scene.Visible or isFilmed).toBe(false)
		expect(hud.Visible).toBe(true)
	end)

	it("says what the first species paid too", function()
		push({ tutorial = { step = 2, goal = "deliver" }, collectionDue = {} })
		bring({ { species = "meadow_common" } }, 1)
		reveal()
		expect(Probe.shows(scene, "+1/s and +60 coins")).toBe(true)
	end)

	it("plays once: the second one has the tag alone", function()
		bring({ { species = "meadow_common" } }, 1)
		ClientHarness.advance(harness, LOOK.Seconds + 0.01)
		bring({ { species = "meadow_uncommon" } }, 4)
		expect(scene.Visible).toBe(false)
		expect(table.find(tag(), "+3/s")).never.toBeNil()
	end)

	it("throws no papers and moves no camera for who asked for less motion", function()
		obeys = false
		local burst = jest.spyOn(ctx.Effects, "burst")
		bring({ { species = "meadow_common" } }, 1)
		reveal()
		expect(isFilmed).toBe(false)
		expect(Probe.shows(scene, "+1/s")).toBe(true)
		expect(burst).never.toHaveBeenCalled()
	end)
end)

describe("DeliveryScene", function()
	it("shows a shadow, then the beast, its name and what it adds, and gives all back", function()
		bring({ { species = "meadow_epic" } }, 20)
		expect(scene.Visible and isFilmed and not hud.Visible).toBe(true)
		expect(Probe.shows(scene, "Thundernap")).toBe(false)

		reveal()
		expect(Probe.shows(scene, "Thundernap")).toBe(true)
		expect(Probe.shows(scene, "+20/s")).toBe(true)

		ClientHarness.advance(harness, LOOK.Seconds)
		expect(scene.Visible or isFilmed).toBe(false)
		expect(hud.Visible).toBe(true)
	end)

	it("plays once for each kind", function()
		bring({ { species = "meadow_epic" } }, 20)
		ClientHarness.advance(harness, LOOK.Seconds + 0.01)
		bring({ { species = "meadow_epic" } }, 40)
		expect(scene.Visible).toBe(false)
		expect(table.find(tag(), "Thundernap")).never.toBeNil()

		bring({ { species = "meadow_common", mutation = "Crystal" } }, 44)
		expect(scene.Visible).toBe(true)
		reveal()
		expect(Probe.shows(scene, "Crystal Meadow Snoozer")).toBe(true)
		expect(Probe.shows(scene, "+4/s")).toBe(true)
	end)

	it("keeps the camera of who asked for less motion, and tells the same", function()
		obeys = false
		bring({ { species = "meadow_epic" } }, 20)
		expect(isFilmed).toBe(false)
		reveal()
		expect(scene.Visible).toBe(true)
		expect(Probe.shows(scene, "Thundernap")).toBe(true)
	end)
end)

describe("DeliveryScene and a busy player", function()
	it("does not play over an open window, but waits a moment for one that closes", function()
		ctx.PanelControls.open("Shop")
		bring({ { species = "meadow_epic" } }, 20)
		expect(scene.Visible).toBe(false)
		expect(#tag() > 0).toBe(true)
		ClientHarness.advance(harness, LOOK.Wait / 2)
		ctx.PanelControls.close()
		ClientHarness.advance(harness, 0.01)
		expect(scene.Visible).toBe(true)
	end)

	it("gives up on who stays in the window", function()
		ctx.PanelControls.open("Shop")
		bring({ { species = "meadow_epic" } }, 20)
		ClientHarness.advance(harness, LOOK.Wait + 0.1)
		ctx.PanelControls.close()
		ClientHarness.advance(harness, 0.01)
		expect(scene.Visible).toBe(false)
	end)

	it("ends when the player trains", function()
		bring({ { species = "meadow_epic" } }, 20)
		push({ training = { speed = 0, at = 1000, rate = 5, boostedUntil = 0 } })
		expect(scene.Visible or isFilmed).toBe(false)
		expect(hud.Visible).toBe(true)
	end)
end)
