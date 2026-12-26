--!strict
-- Tests for what calls on the HUD at once (spec 012, BH): the goal, the shop, the marks and the treadmill take turns,
-- and only one of them pulses.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)
local tripsDone = require(ReplicatedStorage.Tests.fixtures.TripsDone)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local TUCKED = tripsDone({ "nap" })

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screens: { ClientContext.ScreenHandle }
local stop: () -> ()

-- A player beside their treadmill who has just ended the tutorial, with something new in the index and a step of the
-- ladder for sale.
beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	local center = WorldLayout.plot(1).treadmill
	harness.ownPosition = Vector3.new(center.x, 3, center.z)
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	screens = {
		require(UI.Hud.GoalLine).build(stage, ctx),
		require(UI.Hud.PanelButtons).build(stage, ctx),
		require(UI.Hud.TreadmillPrompt).build(stage, ctx),
	}
	stop = require(UI.Motion).start(harness.frame)
	ShopSteps.pushRaw(harness, { plot = 1, tutorial = { step = 6 } })
	ShopSteps.pushRaw(harness, {}, { "tutorial" })
	ShopSteps.push(harness, { forSale = { "SpeedX2" } })
	require(UI.Hud.PanelMarks).set("Index", true)
end)

afterEach(function()
	stop()
	for _, screen in screens do
		screen.destroy()
	end
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- The names of the buttons that pulse on the stage, or of the marks, while a second goes by.
local function calling(): { string }
	local moved: { [string]: boolean } = {}
	-- Past the pop of what has just come.
	task.wait(0.5)
	local before: { [UIScale]: number } = {}
	for _, found in stage:GetDescendants() do
		if found:IsA("UIScale") then
			before[found] = found.Scale
		end
	end
	for _ = 1, 30 do
		harness.frame:Fire(1 / 30)
		for scale, value in before do
			if math.abs(scale.Scale - value) > 0.01 then
				local holder = assert(scale.Parent, "expected a scale on something")
				local button = holder:FindFirstChildWhichIsA("GuiButton", true)
				moved[(button or holder).Name] = true
			end
		end
	end
	local names = {}
	for name in moved do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

describe("What calls on the HUD", function()
	it("is never the treadmill beside a goal that is done elsewhere", function()
		ShopSteps.pushRaw(harness, { goals = ShopSteps.before("upgrades3"), goalTally = TUCKED })
		expect(calling()).toEqual({ "OpenShop" })
	end)

	it("is the goal alone while it asks for a first nap", function()
		ShopSteps.pushRaw(
			harness,
			{ goals = ShopSteps.before("speed300"), pen = { { species = "meadow_rare" } } }
		)
		expect(calling()).toEqual({ "GoalButton" })
	end)

	it("is the treadmill beside it once the goal does not, and the shop away from it", function()
		ShopSteps.pushRaw(harness, { goals = ShopSteps.before("speed300"), goalTally = TUCKED })
		expect(calling()).toEqual({ "PromptButton" })

		harness.ownPosition = Vector3.new(0, 3, 0)
		ClientHarness.advance(harness, require(UI.Theme).Progress.CheckSeconds)
		expect(calling()).toEqual({ "OpenShop" })
	end)

	it("is the invitation alone while it shows", function()
		local screen = require(UI.Hud.InviteOffer).build(stage, ctx)
		table.insert(screens, screen)
		harness.ownPosition = Vector3.new(0, 3, 0)
		ShopSteps.pushRaw(harness, { goals = ShopSteps.before("speed300"), goalTally = TUCKED })
		jest.spyOn(ctx.GiftControls, "isOffering").mockReturnValue(true)
		-- Reason: the context types this signal as one that is only listened to.
		local changed = ctx.GiftControls.Changed :: any
		changed:Fire()
		expect((screen.instance :: Frame).Visible).toBe(true)
		expect(calling()).toEqual({ "InviteOfferButton" })
	end)
end)
