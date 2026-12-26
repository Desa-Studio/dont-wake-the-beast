--!strict
-- Tests for GiantBar: what everybody reads of the giant that wakes up, and the little that who carries a
-- beast does (spec 007, G1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local GiantSteps = require(ReplicatedStorage.Tests.client.GiantSteps)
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

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle
local root: Frame

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	harness.ownPosition = GiantSteps.light()
	stage = Stage.mount()
	screen = require(UI.Hud.GiantBar).build(stage, ctx)
	root = screen.instance :: Frame
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function fill(): number
	local bar = root:FindFirstChild("ProgressBar") :: Frame
	return (bar:FindFirstChild("Fill") :: Frame).Size.X.Scale
end

local function openness(): number
	return (root:FindFirstChild("Eye") :: Frame):GetAttribute("Open") :: number
end

describe("GiantBar", function()
	it("shows nothing until one wakes up, and nothing once it is over", function()
		expect(root.Visible).toBe(false)
		GiantSteps.push(harness)
		expect(root.Visible).toBe(true)
		ShopSteps.pushRaw(harness, {}, { "giant" })
		expect(root.Visible).toBe(false)
	end)

	it("warns first, and then says what to do", function()
		GiantSteps.push(harness, { stirsAt = 995, wakesAt = 1010, endsAt = 1070 })
		expect(Probe.shows(root, "The Bull is stirring!")).toBe(true)
		harness.ownPosition = GiantSteps.light()
		ClientHarness.advance(harness, 1)
		expect(Probe.shows(root, "Get ready to calm it!")).toBe(true)
		ClientHarness.advance(harness, 9.5)
		expect(Probe.shows(root, "Calm the Bull!")).toBe(true)
	end)

	it(
		"says from far away what it pays, how far it is and which way, and beside it to press",
		function()
			harness.ownPosition = GiantSteps.light() + Vector3.new(0, 0, 100)
			GiantSteps.push(harness, { stirsAt = 995, wakesAt = 1010, endsAt = 1070 })
			local arrow = root:FindFirstChild("Arrow") :: Frame
			-- The pen of a new player makes nothing: the least it pays.
			expect(Probe.shows(root, "Calm it for +150!")).toBe(true)
			expect(arrow.Visible).toBe(true)
			GiantSteps.push(harness)
			expect(Probe.shows(root, "+150 · 100 studs")).toBe(true)
			expect(arrow.Visible).toBe(true)
			Stage.still(root)
			-- As large as its eye, so that it is read on a phone.
			expect(arrow.AbsoluteSize.X).toBeGreaterThanOrEqual(
				(root:FindFirstChild("Eye") :: Frame).AbsoluteSize.X * 0.8
			)
			harness.ownPosition = GiantSteps.light()
			ClientHarness.advance(harness, 0.2)
			expect(Probe.shows(root, "Press Calm!")).toBe(true)
			expect(arrow.Visible).toBe(false)
		end
	)
end)

describe("GiantBar and the calm it has", function()
	it("fills with the calm of all, says how many are at it and when the player is paid", function()
		harness.ownPosition = GiantSteps.light()
		GiantSteps.push(harness, {
			goal = 95,
			bar = { value = 19, at = 1000, rate = 8 },
			calming = true,
		})
		expect(fill()).toBeCloseTo(0.2)
		expect(Probe.shows(root, "8 calming it")).toBe(true)
		ClientHarness.advance(harness, 5)
		expect(fill()).toBeCloseTo(59 / 95)
		expect(Probe.shows(root, "8 on it, reward ready!")).toBe(true)
		GiantSteps.push(harness, { helped = 6 })
		expect(Probe.shows(root, "Press Calm!")).toBe(true)
	end)
end)

describe("GiantBar without anything to fill", function()
	local function hasTrack(): boolean
		return (root:FindFirstChild("ProgressBar") :: Frame).Visible
	end

	it("has no bar while the giant only stirs, nor as it sneezes", function()
		harness.ownPosition = GiantSteps.light()
		GiantSteps.push(harness, { stirsAt = 995, wakesAt = 1010, endsAt = 1070 })
		expect(hasTrack()).toBe(false)
		expect(Probe.shows(root, "Get ready to calm it!")).toBe(true)
		ClientHarness.advance(harness, 10.5)
		expect(hasTrack()).toBe(true)
		expect(Probe.shows(root, "Get ready to calm it!")).toBe(false)
		GiantSteps.push(harness, { ending = "Sneezed", endedAt = harness.clock:now() })
		expect(hasTrack()).toBe(false)
	end)
end)

describe("GiantBar and its eye", function()
	it("opens its eye as the time goes by", function()
		GiantSteps.push(harness)
		ClientHarness.advance(harness, 1)
		local before = openness()
		ClientHarness.advance(harness, 30)
		ClientHarness.advance(harness, 1)
		expect(openness() > before).toBe(true)
	end)
end)

describe("GiantBar at the end", function()
	it("says good night, and what the player got", function()
		GiantSteps.push(harness, { ending = "Calmed", endedAt = 1000, paid = 1250 })
		expect(Probe.shows(root, "Good night, Bull!")).toBe(true)
		expect(Probe.shows(root, `+{Format.short(1250)} coins`)).toBe(true)
		GiantSteps.push(harness, { ending = "Calmed", endedAt = 1000 })
		expect(Probe.shows(root, "Beasts sleep tight!")).toBe(true)
	end)

	it("itches, sneezes and laughs", function()
		GiantSteps.push(harness, { ending = "Sneezed", endedAt = 1000 })
		expect(Probe.shows(root, "Ah... aah...")).toBe(true)
		ClientHarness.advance(harness, 1.5)
		expect(Probe.shows(root, "ACHOO!")).toBe(true)
		expect(Probe.shows(root, "Hee hee! No harm done!")).toBe(true)
	end)
end)

describe("GiantBar for who asked for another way", function()
	it("turns no arrow against the one they follow", function()
		harness.ownPosition = GiantSteps.light() + Vector3.new(40, 0, 60)
		GiantSteps.push(harness)
		ClientHarness.advance(harness, 1)
		local arrow = root:FindFirstChild("Arrow") :: Frame
		expect(arrow.Visible).toBe(true)

		ctx.TutorialView.leadTo("Treadmill")
		ClientHarness.advance(harness, 1)
		expect(root.Visible).toBe(true)
		expect(arrow.Visible).toBe(false)

		-- A minute later nothing leads them there any more.
		harness.frame:Fire(61)
		ClientHarness.advance(harness, 60)
		GiantSteps.push(harness, { stirsAt = 1060, wakesAt = 1061, endsAt = 1130 })
		ClientHarness.advance(harness, 2)
		expect(arrow.Visible).toBe(true)
	end)

	it("nor against the one of their goal, which comes by itself", function()
		harness.ownPosition = GiantSteps.light() + Vector3.new(40, 0, 60)
		ShopSteps.pushRaw(harness, { plot = 1, speed = 200, goals = ShopSteps.before("speed1000") })
		GiantSteps.push(harness, nil, { goalBeast = { x = 0, z = -300 } })
		harness.frame:Fire(1)
		ClientHarness.advance(harness, 1)
		expect(ctx.TutorialView.isLeading()).toBe(true)
		expect((root:FindFirstChild("Arrow") :: Frame).Visible).toBe(false)
	end)
end)

describe("GiantBar with a beast in the arms", function()
	it("is one line, without the bar", function()
		ShopSteps.carry(harness, 1)
		GiantSteps.push(harness)
		local line = stage:FindFirstChild("GiantLine", true) :: Frame
		expect(root.Visible).toBe(false)
		expect(line.Visible).toBe(true)
		-- Their Calm is for the beast: this only tells.
		expect(Probe.texts(line)).toEqual({ "The Bull woke up!" })
		ShopSteps.pushRaw(harness, { trip = {} })
		expect(root.Visible).toBe(true)
		expect(line.Visible).toBe(false)
	end)
end)

describe("GiantBar for who would get there late", function()
	it("says so in a moment, and sends nobody", function()
		harness.ownPosition = GiantSteps.light() + Vector3.new(0, 0, -900)
		GiantSteps.push(harness)
		local line = stage:FindFirstChild("GiantLine", true) :: Frame
		expect(root.Visible).toBe(false)
		expect(Probe.texts(line)).toEqual({ "Too late for the Bull this time!" })
		expect(line.Visible).toBe(true)
		ClientHarness.advance(harness, 5)
		expect(line.Visible).toBe(false)
		expect(root.Visible).toBe(false)
	end)
end)

-- What is read at the top center: the sentence of the tutorial, the line of the giant or its bar.
local function speaks(): { string }
	local found = {}
	for _, name in { "TutorialHint", "GiantLine", "GiantBar" } do
		if (stage:FindFirstChild(name) :: Frame).Visible then
			table.insert(found, name)
		end
	end
	return found
end

local STEP = { step = 1, goal = "capture" }

describe("GiantBar in the tutorial", function()
	it("says nothing of a giant, from when it stirs to its end: the step speaks", function()
		local hint = require(UI.Hud.TutorialHint).build(stage, ctx)
		for _, step in { 1, 4, 5, 6 } do
			ShopSteps.pushRaw(harness, { tutorial = { step = step, goal = "capture" } })
			GiantSteps.push(harness, { stirsAt = 995, wakesAt = 1010, endsAt = 1070 })
			expect(speaks()).toEqual({ "TutorialHint" })
			GiantSteps.push(harness)
			expect(speaks()).toEqual({ "TutorialHint" })
			GiantSteps.push(harness, { ending = "Calmed", endedAt = harness.clock:now() })
			expect(speaks()).toEqual({ "TutorialHint" })
			ShopSteps.pushRaw(harness, {}, { "giant" })
		end
		hint.destroy()
	end)

	it("does not say that it is too late either", function()
		local hint = require(UI.Hud.TutorialHint).build(stage, ctx)
		ShopSteps.pushRaw(harness, { tutorial = STEP })
		harness.ownPosition = GiantSteps.light() + Vector3.new(0, 0, -900)
		GiantSteps.push(harness)
		expect(speaks()).toEqual({ "TutorialHint" })
		hint.destroy()
	end)

	it("shows how it goes to who calms it all the same, and what it paid them", function()
		local hint = require(UI.Hud.TutorialHint).build(stage, ctx)
		ShopSteps.pushRaw(harness, { tutorial = STEP })
		GiantSteps.push(harness, { calming = true })
		expect(speaks()).toEqual({ "GiantBar" })
		GiantSteps.push(harness, { ending = "Calmed", endedAt = harness.clock:now(), paid = 150 })
		expect(speaks()).toEqual({ "GiantBar" })
		expect(Probe.shows(root, "+150 coins")).toBe(true)
		ClientHarness.advance(harness, 5)
		expect(speaks()).toEqual({ "TutorialHint" })
		hint.destroy()
	end)
end)

describe("GiantBar and the steps of the tutorial", function()
	it("does not cover the way to the first coins", function()
		local hint = require(UI.Hud.TutorialHint).build(stage, ctx)
		ShopSteps.pushRaw(harness, { tutorial = { step = 3, goal = "collect" } })
		GiantSteps.push(harness)
		expect(speaks()).toEqual({ "TutorialHint" })
		hint.destroy()
	end)

	it("shows its bar as soon as the tutorial is over", function()
		ShopSteps.pushRaw(harness, { tutorial = STEP })
		GiantSteps.push(harness)
		ClientHarness.advance(harness, 5)
		expect(root.Visible).toBe(false)
		ShopSteps.pushRaw(harness, {}, { "tutorial" })
		expect(root.Visible).toBe(true)
	end)
end)

describe("GiantBar in a narrow window", function()
	it("keeps off the clock of the night", function()
		local layer = Instance.new("Frame")
		layer.Size = UDim2.fromOffset(969, 780)
		layer.Parent = stage
		task.wait()
		local clock = require(UI.Hud.NightClock).build(layer, ctx)
		local bar = require(UI.Hud.GiantBar).build(layer, ctx)
		GiantSteps.push(harness)
		Stage.still(layer)
		local mine, moon = bar.instance :: Frame, clock.instance :: Frame
		local ends = moon.AbsolutePosition.X + moon.AbsoluteSize.X
		expect(mine.AbsolutePosition.X).toBeGreaterThanOrEqual(ends)
		expect(mine.AbsolutePosition.X + mine.AbsoluteSize.X).toBeLessThanOrEqual(
			layer.AbsolutePosition.X + layer.AbsoluteSize.X
		)
		bar.destroy()
		clock.destroy()
	end)
end)
