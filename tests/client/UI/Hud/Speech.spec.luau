--!strict
-- Tests for Speech: one sentence at a time at the top center of the HUD, whoever wants to speak.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
-- In the order in which App mounts them.
local SPEAKERS = { "Announcement", "SecondChanceButton", "DangerOrder", "ZoneName", "TutorialHint" }
table.freeze(SPEAKERS)

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local layer: Frame
local built: { [string]: ClientContext.ScreenHandle }
local toasts: ClientContext.ScreenHandle

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	layer = Instance.new("Frame")
	layer.Size = UDim2.fromOffset(832, 395)
	layer.Parent = stage
	harness.ownPosition = Vector3.new(0, 3, 0)
	built = {}
	built.Announcement = require(UI.Hud.Announcement).build(layer, ctx)
	built.SecondChanceButton = require(UI.Hud.SecondChanceButton).build(layer, ctx)
	built.DangerOrder = require(UI.Hud.DangerOrder).build(layer, ctx)
	built.ZoneName = require(UI.Hud.ZoneName).build(layer, ctx)
	built.TutorialHint = require(UI.Hud.TutorialHint).build(layer, ctx)
	toasts = require(UI.Hud.TopToasts).build(layer, layer, ctx)
	ShopSteps.pushRaw(harness, { pen = {}, calmCharges = 1 })
	ClientHarness.check(harness)
end)

afterEach(function()
	toasts.destroy()
	for _, screen in built do
		screen.destroy()
	end
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- Who speaks now, once what leaves is gone.
local function speaking(): string
	ClientHarness.advance(harness, 0.3)
	Stage.playOut(require(UI.Theme).Motion.ToastOut.Time * 1.5)
	local names = {}
	for _, name in SPEAKERS do
		if (built[name].instance :: GuiObject).Visible then
			table.insert(names, name)
		end
	end
	return table.concat(names, " ")
end

local function enter(biome: string)
	local gate = WorldLayout.gate(biome)
	local inside = if WorldLayout.biomeAt(gate.center.z + 60) == biome then 60 else -60
	harness.ownPosition = Vector3.new(0, 3, gate.center.z + inside)
end

local function teach()
	ShopSteps.pushRaw(harness, { tutorial = { step = 5, goal = "bring" } })
end

local function appear()
	ShopSteps.pushRaw(harness, { legendary = { species = "meadow_legendary", biome = "Meadow" } })
end

local function scare()
	local beast =
		{ id = "b1", species = "meadow_common", value = 10, at = harness.clock:now(), rate = 5 }
	ShopSteps.pushRaw(harness, { trip = { beast } })
end

describe("Speech", function()
	it("gives the word to the first, one at a time", function()
		teach()
		expect(speaking()).toBe("TutorialHint")
		enter("Swamp")
		expect(speaking()).toBe("ZoneName")
		appear()
		expect(speaking()).toBe("Announcement")
		scare()
		expect(speaking()).toBe("DangerOrder")
	end)

	it("gives it back when the first is done", function()
		teach()
		appear()
		scare()
		expect(speaking()).toBe("DangerOrder")
		ShopSteps.pushRaw(harness, { trip = {} })
		expect(speaking()).toBe("Announcement")
		ShopSteps.pushRaw(harness, {}, { "legendary" })
		expect(speaking()).toBe("TutorialHint")
	end)

	it("is silent under a toast, a panel and the offer of a Second Chance", function()
		teach()
		require(UI.Primitives.Toast).show("Got it!", "good")
		expect(speaking()).toBe("")
		expect(Stage.waitFor(function()
			return (built.TutorialHint.instance :: Frame).Visible
		end)).toBe(true)

		ctx.PanelControls.open("Shop")
		expect(speaking()).toBe("")
		ctx.PanelControls.close()
		local now = harness.clock:now()
		ShopSteps.pushRaw(harness, {
			escape = { openedAt = now, endsAt = now + 60, requested = false },
		})
		expect(speaking()).toBe("SecondChanceButton")
	end)

	it("does not say late the name of a biome that was passed under something else", function()
		appear()
		enter("Swamp")
		expect(speaking()).toBe("Announcement")
		ShopSteps.pushRaw(harness, {}, { "legendary" })
		expect(speaking()).toBe("")
	end)
end)

describe("Speech on the first trip of a new player", function()
	it("does not let the news of far biomes take the only instruction away", function()
		ShopSteps.pushRaw(harness, { tutorial = { step = 1, goal = "capture" } })
		appear()
		expect(speaking()).toBe("TutorialHint")
		ShopSteps.pushRaw(harness, { tutorial = { step = 2, goal = "deliver" } })
		expect(speaking()).toBe("TutorialHint")
		scare()
		expect(speaking()).toBe("DangerOrder")
	end)

	it("lets the news speak again once the coins of the first beast are taken", function()
		ShopSteps.pushRaw(harness, { tutorial = { step = 2, goal = "deliver" } })
		appear()
		ShopSteps.pushRaw(harness, { tutorial = { step = 3, goal = "collect" } })
		expect(speaking()).toBe("TutorialHint")
		-- Not what a beast in the arms asks for.
		scare()
		expect(speaking()).toBe("DangerOrder")
		ShopSteps.pushRaw(harness, { trip = {}, tutorial = { step = 4, goal = "train" } })
		expect(speaking()).toBe("Announcement")
	end)

	it("lets the news speak while an upgrade cannot be paid, which looks the same", function()
		ShopSteps.pushRaw(harness, { tutorial = { step = 6, goal = "collect" } })
		appear()
		expect(speaking()).toBe("Announcement")
	end)
end)
