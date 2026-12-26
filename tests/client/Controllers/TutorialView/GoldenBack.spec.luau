--!strict
-- Tests for the arrow of who comes back another day without the golden beast of the tutorial (spec 013): it leads
-- there by itself, and the shop, the goals and the index are where they always are.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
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

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- Long enough for the arrow to look again at where it leads.
local function wait()
	harness.clock:advance(0.6)
	harness.frame:Fire(0.6)
end

local function push(values: { [string]: unknown }, cleared: { string }?)
	ShopSteps.pushRaw(harness, values, cleared)
	wait()
end

describe("The golden beast that still waits", function()
	it("has the arrow of who does nothing else, until it is gone", function()
		push({ plot = 1, goals = 0, golden = { x = 3040, z = 3020 } })
		expect(ctx.TutorialView.isLeading()).toBe(true)
		expect(ctx.TutorialView.isAsked()).toBe(false)
		expect(ctx.TutorialView.view()).toBeNil()

		ShopSteps.carry(harness, 1)
		wait()
		expect(ctx.TutorialView.isLeading()).toBe(false)
		push({ trip = {} }, { "golden" })
		-- To the beast of the goal, which is any: not to where the golden one was.
		local arrow = harness.viewRoot:FindFirstChild("TutorialArrow", true) :: Model?
		expect(arrow ~= nil and arrow:GetPivot().Position.X > 1000).toBe(false)
	end)

	it("leaves the arrow to what the player asks for", function()
		push({ plot = 1, goals = 0, golden = { x = 3040, z = 3020 } })
		ctx.TutorialView.leadTo("Treadmill")
		expect(ctx.TutorialView.isAsked()).toBe(true)
	end)

	it("hides neither the shop nor the index nor the goal", function()
		local stage = Stage.mount()
		local buttons = require(UI.Hud.PanelButtons).build(stage, ctx)
		local goal = require(UI.Hud.GoalLine).build(stage, ctx)
		push({ plot = 1, goals = 0, golden = { x = 3040, z = 3020 } })
		for _, name in { "OpenShop", "IndexButton" } do
			local button = assert(stage:FindFirstChild(name, true), name)
			expect({ name, (button.Parent :: Frame).Visible }).toEqual({ name, true })
		end
		expect((goal.instance :: Frame).Visible).toBe(true)
		goal.destroy()
		buttons.destroy()
		stage:Destroy()
	end)

	it("ignores a place that is none", function()
		-- Reason: the cases mix what a broken message could hold.
		local BROKEN: { any } = { 7, { x = 1 }, { x = 0 / 0, z = 1 }, { x = "a", z = 1 } }
		for _, broken in BROKEN do
			push({ plot = 1, golden = broken })
			expect(ctx.TutorialView.isLeading()).toBe(false)
		end
	end)
end)

describe("The beast of a goal", function()
	local AT = { x = 3040, z = 3020 }

	it("has the arrow by itself while its goal is the one that is asked for", function()
		push({ plot = 1, goals = 1, pen = {}, goalBeast = AT })
		expect(assert(ctx.GoalControls.view(), "expected a goal").goal.Id).toBe("rare1")
		expect(ctx.TutorialView.isLeading()).toBe(true)

		-- The bed goes before it.
		push({ pen = { { species = "meadow_rare" } } })
		expect(assert(ctx.GoalControls.view(), "expected a goal").goal.Id).toBe("nap")
		expect(ctx.TutorialView.isLeading()).toBe(false)
	end)

	it("is where a press on its goal leads, until it is not there", function()
		push({ plot = 1, goals = 1, pen = {}, goalBeast = AT })
		ctx.GoalControls.lead()
		wait()
		expect(ctx.TutorialView.isAsked()).toBe(true)
		local arrow = assert(harness.viewRoot:FindFirstChild("TutorialArrow", true)) :: Model
		local tip = arrow:GetPivot().Position
		expect({ math.round(tip.X), math.round(tip.Z) }).toEqual({ AT.x, AT.z })

		push({}, { "goalBeast" })
		expect(ctx.TutorialView.isAsked()).toBe(false)
	end)
end)
