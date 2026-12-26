--!strict
-- Tests for Speech: one sentence at a time at the top center of the HUD, whoever wants to speak.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Trove = require(ReplicatedStorage.Packages.Trove)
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

-- A beast that no step of the tutorial keeps asleep.
local function scare()
	local beast =
		{ id = "b1", species = "meadow_epic", value = 10, at = harness.clock:now(), rate = 5 }
	ShopSteps.pushRaw(harness, { trip = { beast } })
end

describe("Speech", function()
	it("gives the word to the first, one at a time", function()
		enter("Swamp")
		expect(speaking()).toBe("ZoneName")
		appear()
		expect(speaking()).toBe("Announcement")
		scare()
		expect(speaking()).toBe("DangerOrder")
	end)

	it("gives it back when the first is done", function()
		appear()
		scare()
		expect(speaking()).toBe("DangerOrder")
		ShopSteps.pushRaw(harness, { trip = {} })
		expect(speaking()).toBe("Announcement")
		ShopSteps.pushRaw(harness, {}, { "legendary" })
		expect(speaking()).toBe("")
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

describe("Speech of a danger and the toasts", function()
	it("gives it to the danger over a toast, which waits for it to end", function()
		local Toast = require(UI.Primitives.Toast)
		scare()
		Toast.show("You got a cart!", "good")
		expect({ speaking(), Toast.isShowing() }).toEqual({ "DangerOrder", false })
		ShopSteps.pushRaw(harness, { trip = {} })
		expect({ speaking(), Toast.isShowing() }).toEqual({ "", true })
	end)

	it("has a toast wait too while somebody calms the beast, who asks to stand still", function()
		local Toast = require(UI.Primitives.Toast)
		scare()
		ShopSteps.pushRaw(harness, { helper = { name = "Kid2", endsAt = harness.clock:now() + 2 } })
		Toast.show("You got a cart!", "good")
		expect(Toast.isShowing()).toBe(false)
		ShopSteps.pushRaw(harness, { trip = {} }, { "helper" })
		expect(Toast.isShowing()).toBe(true)
	end)

	it("lets a panel answer, whoever calms the beast meanwhile", function()
		local Toast = require(UI.Primitives.Toast)
		scare()
		ShopSteps.pushRaw(harness, { helper = { name = "Kid2", endsAt = harness.clock:now() + 2 } })
		ctx.PanelControls.open("Shop")
		Toast.show("Not enough coins!", "bad")
		expect(Toast.isShowing()).toBe(true)
		ctx.PanelControls.close()
		expect(Toast.isShowing()).toBe(false)
	end)

	it("lets the toasts speak again when the screen goes in the middle of a danger", function()
		local Toast = require(UI.Primitives.Toast)
		scare()
		built.DangerOrder.destroy()
		Toast.show("Got it!", "good")
		expect(Toast.isShowing()).toBe(true)
	end)
end)

describe("Speech in the tutorial", function()
	local GOALS = { "capture", "deliver", "collect", "train", "bring", "upgrade" }

	it(
		"leaves the word to the step, whatever happens in the world, in every one of them",
		function()
			for step, goal in GOALS do
				ShopSteps.pushRaw(harness, { tutorial = { step = step, goal = goal } })
				appear()
				enter(if step % 2 == 0 then "Swamp" else "Canyon")
				expect({ step, speaking() }).toEqual({ step, "TutorialHint" })
				ShopSteps.pushRaw(harness, {}, { "legendary" })
			end
		end
	)

	it("still says that the beast is about to wake up", function()
		for step, goal in GOALS do
			ShopSteps.pushRaw(harness, { tutorial = { step = step, goal = goal } })
			appear()
			scare()
			expect({ step, speaking() }).toEqual({ step, "DangerOrder" })
			ShopSteps.pushRaw(harness, { trip = {} }, { "legendary" })
		end
	end)

	it("lets the news speak again once it is over", function()
		teach()
		expect(speaking()).toBe("TutorialHint")
		ShopSteps.pushRaw(harness, {}, { "tutorial" })
		Stage.waitFor(function()
			return not require(UI.Primitives.Toast).isShowing()
		end, 5)
		appear()
		expect(speaking()).toBe("Announcement")
	end)
end)

describe("Speech of who the player answers", function()
	-- A voice that wants to speak as `speaker` in the tutorial, about the player or not.
	local function mayAs(speaker: any, isOwn: boolean): boolean
		local trove = Trove.new()
		local voice = require(UI.Hud.Speech).join(layer, ctx, speaker, trove, function() end)
		voice.want(true, isOwn)
		local may = voice.may()
		trove:Clean()
		return may
	end

	it("silences every one of them in the tutorial but what is about the player", function()
		teach()
		for _, speaker in { "Banner", "Wonder", "Giant", "Zone", "Invite", "Goal" } do
			expect({ speaker, mayAs(speaker, false) }).toEqual({ speaker, false })
		end
		expect({ mayAs("Trip", false), mayAs("Giant", true) }).toEqual({ true, true })
	end)
end)
